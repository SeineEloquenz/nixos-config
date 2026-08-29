{ config, lib, pkgs, ... }:

let
  host = config.networking.hostName;

  bind = lib.mine.hostIp host;
  otlpPort = 4317;

  telemetryPort = 8888;

  lokiOtlp = "http://127.0.0.1:3100/otlp";
  prometheusWrite = "http://127.0.0.1:9090/api/v1/write";

  collectionInterval = "60s";

  stateDir = "/var/lib/opentelemetry-collector";

  queue = {
    enabled = true;
    storage = "file_storage";
    queue_size = 5000;
  };

  caCert = ../../files/otel/ca.pem;
  serverCert = ../../files/otel/obs-server.pem;

  localScrape = {
    otelcol = "127.0.0.1:${toString telemetryPort}";
  } // config.services.fleetTelemetry.scrape;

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
  };

  # SYSLOG_IDENTIFIER first so the unit overrides it; entries without a unit
  # (sudo, sshd-session, systemd itself) would otherwise land in unknown_service
  serviceNameStatements = [
    ''set(attributes["service.name"], body["SYSLOG_IDENTIFIER"]) where body["SYSLOG_IDENTIFIER"] != nil''
    ''set(attributes["service.name"], body["_SYSTEMD_UNIT"]) where body["_SYSTEMD_UNIT"] != nil''
    # nginx access logs arrive tagged over /dev/log but attributed to nginx.service
    ''set(attributes["service.name"], "nginx-access") where body["SYSLOG_IDENTIFIER"] == "nginx_access"''
  ];

  # any template instance can be unbounded (sshd@ embeds the peer address,
  # systemd-coredump@ one per dump); service.name is a Loki index label, so each
  # distinct value opens its own stream. The full unit stays in systemd.unit.
  serviceNameNormalise = [
    ''replace_pattern(attributes["service.name"], "^([^@]+)@.+$", "$1@")''
    ''replace_pattern(attributes["service.name"], "^session-[0-9]+\\.scope$", "session.scope")''
  ];

  attributeStatements = lib.mapAttrsToList (
    attr: field: ''set(attributes["${attr}"], body["${field}"]) where body["${field}"] != nil''
  ) journalAttributes;

  severityStatements = lib.flatten (
    lib.mapAttrsToList (prio: name: [
      ''set(severity_number, SEVERITY_NUMBER_${name}) where body["PRIORITY"] == "${prio}"''
      ''set(severity_text, "${name}") where body["PRIORITY"] == "${prio}"''
    ]) severityByPriority
  );
in
{
  # the gateway owns opentelemetry-collector on this host; the agent would collide on the unit
  services.fleetTelemetry.enable = false;

  networking.firewall.allowedTCPPorts = [ otlpPort ];

  users.groups.otel = { };

  sops.secrets.otel-server-key = {
    sopsFile = lib.mine.secretFile "obs/otel-server-key.pem";
    format = "binary";
    mode = "0440";
    group = "otel";
  };

  systemd.services.opentelemetry-collector = {
    path = [ pkgs.systemd ];
    serviceConfig.SupplementaryGroups = [ "otel" ];
  };

  services.opentelemetry-collector = {
    enable = true;
    package = pkgs.opentelemetry-collector-contrib;

    settings = {
      extensions.file_storage = {
        directory = stateDir;
        create_directory = true;
      };

      receivers = {
        otlp.protocols.grpc = {
          endpoint = "${bind}:${toString otlpPort}";
          # agents ship journald bodies unparsed, which overruns the 4 MiB default
          max_recv_msg_size_mib = 16;
          tls = {
            cert_file = serverCert;
            key_file = config.sops.secrets.otel-server-key.path;
            client_ca_file = caCert;
            min_version = "1.3";
          };
        };

        hostmetrics = {
          collection_interval = collectionInterval;
          scrapers = {
            cpu = { };
            load = { };
            memory = { };
            disk = { };
            filesystem = { };
            network = { };
            paging = { };
            processes = { };
          };
        };

        # persists the read cursor, so a restart does not skip the journal it missed
        journald.storage = "file_storage";

        prometheus.config.scrape_configs = lib.mapAttrsToList (job: target: {
          job_name = job;
          scrape_interval = collectionInterval;
          static_configs = [ { targets = [ target ]; } ];
        }) localScrape;
      };

      processors = {
        memory_limiter = {
          check_interval = "5s";
          limit_percentage = 70;
          spike_limit_percentage = 20;
        };

        resourcedetection = {
          detectors = [ "system" ];
          system = {
            hostname_sources = [ "os" ];
            resource_attributes = {
              "host.name".enabled = true;
              "os.type".enabled = false;
            };
          };
        };

        "resource/scrape" = {
          attributes = [
            {
              pattern = "^(host|service|process|telemetry|os|container)_";
              action = "delete";
            }
          ];
        };

        batch = {
          send_batch_size = 8192;
          send_batch_max_size = 8192;
          timeout = "10s";
        };

        "transform/journal" = {
          error_mode = "ignore";
          log_statements = [
            {
              context = "log";
              statements =
                serviceNameStatements
                ++ serviceNameNormalise
                ++ attributeStatements
                ++ severityStatements
                # every statement above reads the journald map body; replacing it must stay last
                ++ [ ''set(body, body["MESSAGE"]) where body["MESSAGE"] != nil'' ];
            }
          ];
        };

        "groupbyattrs/journal".keys = [ "service.name" ];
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
        extensions = [ "file_storage" ];

        telemetry.resource."service.instance.id" = host;

        telemetry.metrics.readers = [
          {
            pull.exporter.prometheus = {
              host = "127.0.0.1";
              port = telemetryPort;
            };
          }
        ];

        pipelines = {
          logs = {
            receivers = [ "otlp" ];
            processors = [ "memory_limiter" "transform/journal" "groupbyattrs/journal" "batch" ];
            exporters = [ "otlphttp/loki" ];
          };

          "logs/local" = {
            receivers = [ "journald" ];
            processors = [ "memory_limiter" "resourcedetection" "transform/journal" "groupbyattrs/journal" "batch" ];
            exporters = [ "otlphttp/loki" ];
          };

          metrics = {
            receivers = [ "otlp" ];
            processors = [ "memory_limiter" "batch" ];
            exporters = [ "prometheusremotewrite" ];
          };

          "metrics/local" = {
            receivers = [ "hostmetrics" "prometheus" ];
            processors = [ "memory_limiter" "resourcedetection" "resource/scrape" "batch" ];
            exporters = [ "prometheusremotewrite" ];
          };
        };
      };
    };
  };
}
