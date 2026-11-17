{ config, lib, hostsInfo, ... }:

let
  host = config.networking.hostName;

  certDir = config.security.acme.certs.${hostsInfo.otlpDomain}.directory;

  bind = lib.mine.hostIp host;
  otlpPort = 4317;

  lokiOtlp = "http://127.0.0.1:3100/otlp";
  prometheusWrite = "http://127.0.0.1:9090/api/v1/write";

  queue = {
    enabled = true;
    storage = "file_storage";
    queue_size = 5000;
  };

  caCert = ../../files/otel/ca.pem;

  severityByPriority = {
    "0" = "FATAL"; "1" = "FATAL"; "2" = "FATAL";
    "3" = "ERROR";
    "4" = "WARN";
    "5" = "INFO"; "6" = "INFO";
    "7" = "DEBUG";
  };

  journalAttributes = {
    "systemd.unit" = "_SYSTEMD_UNIT";
    "syslog.identifier" = "SYSLOG_IDENTIFIER";
    "systemd.pid" = "_PID";
    "systemd.transport" = "_TRANSPORT";
    "systemd.invocation_id" = "_SYSTEMD_INVOCATION_ID";
    "process.command" = "_COMM";
    "process.uid" = "_UID";
    "container.name" = "CONTAINER_NAME";
  };

  # SYSLOG_IDENTIFIER first so the unit overrides it; entries without a unit
  # (sudo, sshd-session, systemd itself) would otherwise land in unknown_service
  serviceNameStatements = [
    ''set(attributes["service.name"], body["SYSLOG_IDENTIFIER"]) where body["SYSLOG_IDENTIFIER"] != nil''
    ''set(attributes["service.name"], body["_SYSTEMD_UNIT"]) where body["_SYSTEMD_UNIT"] != nil''
    # nginx access logs arrive tagged over /dev/log but attributed to nginx.service
    ''set(attributes["service.name"], "nginx-access") where body["SYSLOG_IDENTIFIER"] == "nginx_access"''
    ''set(attributes["service.name"], "nginx-stream") where body["SYSLOG_IDENTIFIER"] == "nginx_stream"''
    # docker writes every container line as docker.service, so this has to follow the unit
    ''set(attributes["service.name"], body["CONTAINER_NAME"]) where body["CONTAINER_NAME"] != nil''
  ];

  # any template instance can be unbounded (sshd@ embeds the peer address,
  # systemd-coredump@ one per dump); service.name is a Loki index label, so each distinct
  # value opens its own stream. The full name stays in systemd.unit and container.name.
  serviceNameNormalise = [
    ''replace_pattern(attributes["service.name"], "^([^@]+)@.+$", "$1@")''
    ''replace_pattern(attributes["service.name"], "^session-[0-9]+\\.scope$", "session.scope")''
  ];

  attributeStatements = lib.mapAttrsToList (
    attr: field: ''set(attributes["${attr}"], body["${field}"]) where body["${field}"] != nil''
  ) journalAttributes;

  # docker derives PRIORITY from the stream alone, so a container would take ERROR for
  # every stderr line and arrive with a severity that stops Loki discovering the real one
  severityStatements = lib.flatten (
    lib.mapAttrsToList (prio: name: [
      ''set(severity_number, SEVERITY_NUMBER_${name}) where body["PRIORITY"] == "${prio}" and body["CONTAINER_NAME"] == nil''
      ''set(severity_text, "${name}") where body["PRIORITY"] == "${prio}" and body["CONTAINER_NAME"] == nil''
    ]) severityByPriority
  );

  containerStreamStatements = [
    ''set(attributes["log.iostream"], "stdout") where body["CONTAINER_NAME"] != nil and body["PRIORITY"] == "6"''
    ''set(attributes["log.iostream"], "stderr") where body["CONTAINER_NAME"] != nil and body["PRIORITY"] == "3"''
  ];

  # Loki fills in a level on ingest, but only where severity is still unset, so this stays
  # narrow: a pattern matching anything Loki already reads correctly costs accuracy
  containerSeverityPatterns = [
    # chromium: [MMDD/HHMMSS.uuuuuu:SEVERITY:file:line]
    { level = "INFO"; pattern = ''^\\[[0-9/.]+:(INFO|VERBOSE[0-9]*):''; }
    { level = "WARN"; pattern = ''^\\[[0-9/.]+:WARNING:''; }
    { level = "ERROR"; pattern = ''^\\[[0-9/.]+:ERROR:''; }
    { level = "FATAL"; pattern = ''^\\[[0-9/.]+:FATAL:''; }
    # postgres: 2026-08-29 21:49:29.060 UTC [26] LEVEL:  message
    { level = "INFO"; pattern = ''\\[[0-9]+\\] (LOG|INFO|NOTICE|DETAIL|STATEMENT|HINT):''; }
    { level = "WARN"; pattern = ''\\[[0-9]+\\] WARNING:''; }
    { level = "ERROR"; pattern = ''\\[[0-9]+\\] (ERROR|FATAL|PANIC):''; }
    # nest.js: [Nest] 7  - 08/30/2026, 12:00:36 PM    WARN [Context] message
    { level = "INFO"; pattern = ''^\\[Nest\\] [^\\[]+ LOG \\[''; }
    { level = "WARN"; pattern = ''^\\[Nest\\] [^\\[]+ WARN \\[''; }
    { level = "ERROR"; pattern = ''^\\[Nest\\] [^\\[]+ ERROR \\[''; }
    { level = "FATAL"; pattern = ''^\\[Nest\\] [^\\[]+ FATAL \\[''; }
    { level = "DEBUG"; pattern = ''^\\[Nest\\] [^\\[]+ (DEBUG|VERBOSE) \\[''; }
  ];

  containerSeverityStatements = lib.concatMap ({ level, pattern }: [
    ''set(severity_text, "${level}") where IsMatch(body, "${pattern}")''
    ''set(severity_number, SEVERITY_NUMBER_${level}) where IsMatch(body, "${pattern}")''
  ]) containerSeverityPatterns;
in
{
  services.fleetTelemetry.forward = false;

  networking.firewall.allowedTCPPorts = [ otlpPort ];

  security.acme.certs.${hostsInfo.otlpDomain} = {
    extraDomainNames = [ "${host}.${hostsInfo.internalDomain}" ];
    group = "otel";
    reloadServices = [ "opentelemetry-collector.service" ];
  };

  systemd.services.opentelemetry-collector = {
    wants = [ "acme-${hostsInfo.otlpDomain}.service" ];
    after = [ "acme-${hostsInfo.otlpDomain}.service" ];
  };

  services.opentelemetry-collector = {
    settings = {
      receivers = {
        otlp.protocols.grpc = {
          endpoint = "${bind}:${toString otlpPort}";
          # agents ship journald bodies unparsed, which overruns the 4 MiB default
          max_recv_msg_size_mib = 16;
          tls = {
            cert_file = "${certDir}/fullchain.pem";
            key_file = "${certDir}/key.pem";
            client_ca_file = caCert;
            min_version = "1.3";
          };
        };
      };

      processors = {
        # shares the host with Loki, Prometheus and Grafana
        memory_limiter = {
          check_interval = "5s";
          limit_percentage = 25;
          spike_limit_percentage = 10;
        };

        "transform/journal" = {
          error_mode = "ignore";
          log_statements = [
            {
              context = "log";
              # a string body makes all of these error
              conditions = [ "IsMap(body)" ];
              statements =
                serviceNameStatements
                ++ serviceNameNormalise
                ++ attributeStatements
                ++ severityStatements
                ++ containerStreamStatements
                # every statement above reads the journald map body; replacing it must stay last
                ++ [ ''set(body, body["MESSAGE"]) where body["MESSAGE"] != nil'' ];
            }
            {
              context = "log";
              conditions = [ ''attributes["container.name"] != nil and IsString(body)'' ];
              statements =
                # strip colors
                [ ''replace_pattern(body, "\\x1b\\[[0-9;]*[a-zA-Z]", "")'' ]
                ++ containerSeverityStatements;
            }
          ];
        };

        "groupbyattrs/journal".keys = [ "service.name" ];

        # a full 8192-line batch is about 4 MB, so a few concurrent sends exhaust Loki's ingestion burst
        "batch/loki" = {
          send_batch_size = 2048;
          send_batch_max_size = 2048;
          timeout = "10s";
        };
      };

      exporters = {
        "otlphttp/loki" = {
          endpoint = lokiOtlp;
          sending_queue = queue;
        };

        prometheusremotewrite = {
          endpoint = prometheusWrite;
          resource_to_telemetry_conversion.enabled = true;
        };
      };

      service = {
        pipelines = {
          logs = {
            receivers = [ "otlp" ];
            processors = [ "memory_limiter" "transform/journal" "groupbyattrs/journal" "batch/loki" ];
            exporters = [ "otlphttp/loki" ];
          };

          "logs/local" = {
            receivers = [ "journald" ];
            processors = [ "memory_limiter" "resource/host" "transform/journal" "groupbyattrs/journal" "batch/loki" ];
            exporters = [ "otlphttp/loki" ];
          };

          metrics = {
            receivers = [ "otlp" ];
            processors = [ "memory_limiter" "batch" ];
            exporters = [ "prometheusremotewrite" ];
          };

          "metrics/local" = {
            receivers = [ "hostmetrics" "prometheus" ];
            processors = [ "memory_limiter" "resource/host" "resource/scrape" "batch" ];
            exporters = [ "prometheusremotewrite" ];
          };
        };
      };
    };
  };
}
