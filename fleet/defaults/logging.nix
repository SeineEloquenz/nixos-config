{ config
, lib
, fleetInfo
, ... }:
let
  nodeExporterPort = 9002;
  lokiPort = 3100;
in lib.mkIf false {
  networking.firewall.allowedTCPPorts = [ nodeExporterPort ];

  services.prometheus.exporters = {
    node = {
      enable = true;
      enabledCollectors = [ "systemd" ];
      port = nodeExporterPort;
    };
  };

  services.promtail = {
    enable = true;
    configuration = {
      server.http_listen_port = 28183;
      server.grpc_listen_port = 0;

      positions.filename = "/tmp/positions.yaml";

      clients = [
        {
          url = "http://grafana.${fleetInfo.internalDomain}:${toString lokiPort}/loki/api/v1/push";
        }
      ];

      scrape_configs = [
        {
          job_name = "journal";
          journal.max_age = "12h";
          journal.labels.job = "systemd-journal";
          journal.labels.host = config.networking.hostName;
          relabel_configs = [
            {
              source_labels = [ "__journal__systemd_unit" ];
              target_label = "unit";
            }
          ];
        }
      ];
    };
  };
}
