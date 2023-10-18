{ config
, lib
, fleetInfo
, ... }:
let
  myPrivIp = lib.fleet.privIp config.networking.hostName;
  grafanaPrivIp = lib.fleet.privIp "grafana";

  nodeExporterPort = 9002;
  lokiPort = 3100;
in {
  networking.firewall.interfaces.wgMCG.allowedTCPPorts = [ nodeExporterPort ];

  services.prometheus.exporters = {
    node = {
      enable = true;
      enabledCollectors = [ "systemd" ];
      port = nodeExporterPort;
      listenAddress = myPrivIp;
    };
  };

  services.promtail = {
    enable = true;
    configuration = {
      server.http_listen_port = 28183;
      server.grpc_listen_port = 0;
      server.http_listen_address = myPrivIp;
      server.grpc_listen_address = myPrivIp;

      positions.filename = "/tmp/positions.yaml";

      clients = [
        {
          url = "http://${grafanaPrivIp}:${toString lokiPort}/loki/api/v1/push";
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
