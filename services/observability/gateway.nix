{ config, lib, pkgs, ... }:

let
  host = config.networking.hostName;

  bind = lib.mine.hostIp host;
  otlpPort = 4317;

  telemetryPort = 8888;

  lokiOtlp = "http://127.0.0.1:3100/otlp";
  prometheusWrite = "http://127.0.0.1:9090/api/v1/write";

  collectionInterval = "60s";

  caCert = ../../files/otel/ca.pem;
  serverCert = ../../files/otel/obs-server.pem;
in
{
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
      receivers = {
        otlp.protocols.grpc = {
          endpoint = "${bind}:${toString otlpPort}";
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

        journald = { };
      };

      processors = {
        memory_limiter = {
          check_interval = "5s";
          limit_percentage = 70;
          spike_limit_percentage = 20;
        };

        resourcedetection = {
          detectors = [ "system" ];
          system.hostname_sources = [ "os" ];
        };

        batch = {
          send_batch_size = 8192;
          timeout = "10s";
        };
      };

      exporters = {
        "otlphttp/loki".endpoint = lokiOtlp;

        prometheusremotewrite = {
          endpoint = prometheusWrite;
          resource_to_telemetry_conversion.enabled = true;
        };
      };

      service = {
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
            processors = [ "memory_limiter" "batch" ];
            exporters = [ "otlphttp/loki" ];
          };

          "logs/local" = {
            receivers = [ "journald" ];
            processors = [ "memory_limiter" "resourcedetection" "batch" ];
            exporters = [ "otlphttp/loki" ];
          };

          metrics = {
            receivers = [ "otlp" ];
            processors = [ "memory_limiter" "batch" ];
            exporters = [ "prometheusremotewrite" ];
          };

          "metrics/local" = {
            receivers = [ "hostmetrics" ];
            processors = [ "memory_limiter" "resourcedetection" "batch" ];
            exporters = [ "prometheusremotewrite" ];
          };
        };
      };
    };
  };
}
