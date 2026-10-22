{ config, lib, pkgs, hostsInfo, ... }:

let
  cfg = config.services.fleetTelemetry;

  host = config.networking.hostName;

  gatewayHost = "obs";
  otlpPort = 4317;

  telemetryPort = 8888;

  queueSize = 5000;

  stateDir = "/var/lib/opentelemetry-collector";

  caCert = ../../files/otel/ca.pem;
  clientCert = ../../files/otel + "/${host}.pem";

  dockerLogs = config.virtualisation.docker.enable;
in
{
  options.services.fleetTelemetry = {
    enable = lib.mkEnableOption "fleet OTLP telemetry agent" // { default = true; };

    forward = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Push collected telemetry to the OTLP gateway.";
    };

    collectionInterval = lib.mkOption {
      type = lib.types.str;
      default = "60s";
      description = "How often host metrics are sampled.";
    };

    scrape = lib.mkOption {
      type = with lib.types; attrsOf str;
      default = { };
      description = "Loopback Prometheus endpoints to scrape, keyed by job name.";
    };

    endpoint = lib.mkOption {
      type = lib.types.str;
      default = "${gatewayHost}.${hostsInfo.internalDomain}:${toString otlpPort}";
      description = "OTLP gateway this host pushes its telemetry to.";
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      services.fleetTelemetry.scrape.otelcol = "127.0.0.1:${toString telemetryPort}";

      users.groups.otel = { };

      systemd.services.opentelemetry-collector = {
        path = [ pkgs.systemd ];
        serviceConfig.SupplementaryGroups = [ "otel" ];
      };

      virtualisation.docker.daemon.settings = lib.mkIf dockerLogs {
        log-driver = "journald";
        log-opts.tag = "{{.Name}}";
      };

      # every container shares docker.service's bucket
      services.journald.settings.Journal.RateLimitBurst = lib.mkIf dockerLogs 100000;

      services.opentelemetry-collector = {
        enable = true;
        package = pkgs.opentelemetry-collector-contrib;

        settings = {
          extensions.file_storage = {
            directory = stateDir;
            create_directory = true;
          };

          receivers = {
            hostmetrics = {
              collection_interval = cfg.collectionInterval;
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
              scrape_interval = cfg.collectionInterval;
              static_configs = [ { targets = [ target ]; } ];
            }) cfg.scrape;
          };

          processors = {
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
          };
        };
      };
    }

    (lib.mkIf cfg.forward {
      assertions = [
        {
          assertion = builtins.pathExists clientCert;
          message = "${host} has no telemetry client certificate in files/otel. Run tools/gen-otel-pki.sh to issue one.";
        }
      ];

      sops.secrets.otel-client-key = {
        sopsFile = lib.mine.secretFile "${host}/otel-client-key.pem";
        format = "binary";
        mode = "0440";
        group = "otel";
      };

      services.opentelemetry-collector.settings = {
        processors = {
          memory_limiter = {
            check_interval = "5s";
            limit_percentage = 20;
            spike_limit_percentage = 5;
          };

          # journald bodies reach here unparsed at roughly 1 KB each, so 8192 of them
          # would run past the gateway's OTLP receive limit and the queue would never drain
          "batch/logs" = {
            send_batch_size = 1024;
            send_batch_max_size = 1024;
            timeout = "10s";
          };
        };

        exporters.otlp = {
          endpoint = cfg.endpoint;
          tls = {
            ca_file = caCert;
            cert_file = clientCert;
            key_file = config.sops.secrets.otel-client-key.path;
            min_version = "1.3";
          };
          sending_queue = {
            enabled = true;
            storage = "file_storage";
            queue_size = queueSize;
          };
        };

        service.pipelines = {
          logs = {
            receivers = [ "journald" ];
            processors = [ "memory_limiter" "resourcedetection" "batch/logs" ];
            exporters = [ "otlp" ];
          };

          metrics = {
            receivers = [ "hostmetrics" "prometheus" ];
            processors = [ "memory_limiter" "resourcedetection" "resource/scrape" "batch" ];
            exporters = [ "otlp" ];
          };
        };
      };
    })
  ]);
}
