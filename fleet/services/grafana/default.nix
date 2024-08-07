{ domain }:

{ lib
, config
, fleetInfo
, ... }:
let

  myPrivIp = lib.fleet.privIp config.networking.hostName;

  grafanaPort = 2342;

  prometheusPort = 9001;
  nodeExporterPort = config.services.prometheus.exporters.node.port;
  lokiPort = 3100;

  scrapeConfigs = lib.mapAttrsToList (name: value: {
    job_name = "${name} system";
    static_configs = [ { targets = [ "${lib.fleet.privIp name}:${toString nodeExporterPort}" ]; } ];
  });
in
{
  networking.firewall.allowedTCPPorts = [ grafanaPort ];
  networking.firewall.interfaces.wgMCG.allowedTCPPorts = [ lokiPort ];

  services.grafana = {
    enable = true;
    settings.server = {
      domain = "grafana.${domain}";
      http_port = grafanaPort;
      http_addr = "0.0.0.0";
    };
    provision = {
      enable = true;
      datasources.settings.datasources = [
        {
          name = "Prometheus";
          type = "prometheus";
          isDefault = true;
          url = "http://${myPrivIp}:${toString prometheusPort}";
        }
        {
          name = "Loki";
          type = "loki";
          url = "http://${myPrivIp}:${toString lokiPort}";
        }
      ];

      dashboards.path = ./dashboards;
    };
  };

  services.prometheus = {
    enable = true;
    port = prometheusPort;
    extraFlags = [ "--storage.tsdb.retention.time=30d" ];

    scrapeConfigs = scrapeConfigs fleetInfo.hosts ++ [
      {
        job_name = "Loki";
        static_configs = [ { targets = [ "${myPrivIp}:${toString lokiPort}" ]; } ];
      }
    ];
  };

  services.loki = {
    enable = true;
    configuration = {
      auth_enabled = false;
      server.http_listen_address = myPrivIp;
      server.http_listen_port = lokiPort;

      ingester = {
        lifecycler = {
          address = myPrivIp;
          ring = {
            kvstore.store = "inmemory";
            replication_factor = 1;
          };
          final_sleep = "0s";
        };
        chunk_idle_period = "30m";
        chunk_retain_period = "15m";
        chunk_block_size = 262144;
        chunk_target_size = 1572864;
      };

      schema_config = {
        configs = [
          {
            from = "2024-06-02";
            store = "tsdb";
            object_store = "filesystem";
            schema = "v13";
            index = {
              prefix = "index_";
              period = "24h";
            };
          }
        ];
      };

      storage_config = {
        tsdb_shipper = {
          active_index_directory = "/var/lib/loki/tsdb-shipper-index";
          cache_location = "/var/lib/loki/tsdb-shipper-cache";
          cache_ttl = "24h";
        };

        filesystem = {
          directory = "/var/lib/loki/chunks";
        };
      };

      limits_config = {
        reject_old_samples = true;
        reject_old_samples_max_age = "168h";
      };

      table_manager = {
        retention_deletes_enabled = false;
        retention_period = "0s";
      };

      compactor = {
        working_directory = "/var/lib/loki/retention";
        compactor_ring = {
          kvstore = {
            store = "inmemory";
          };
        };
        compaction_interval = "10m";
        retention_enabled = true;
        retention_delete_delay = "1h";
        retention_delete_worker_count = 32;
        delete_request_store = "filesystem";
      };
    };
  };
}
