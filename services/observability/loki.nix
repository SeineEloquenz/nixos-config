{ ... }:

let
  bind = "127.0.0.1";
  httpPort = 3100;
  grpcPort = 9095;

  dataDir = "/var/lib/loki";

  retention = "720h";
  maxSampleAge = "168h";
  maxLabelsPerSeries = 15;
  ingestRateMb = 4;
  ingestBurstMb = 16;
  perStreamRateLimit = "1MB";
  perStreamBurst = "4MB";
  maxStreams = 5000;

  schemaFrom = "2026-01-01";
in
{
  services.loki = {
    enable = true;

    inherit dataDir;

    configuration = {
      auth_enabled = false;

      server = {
        http_listen_address = bind;
        http_listen_port = httpPort;
        grpc_listen_address = bind;
        grpc_listen_port = grpcPort;
      };

      common = {
        instance_addr = bind;
        path_prefix = dataDir;
        replication_factor = 1;
        ring.kvstore.store = "inmemory";
        storage.filesystem = {
          chunks_directory = "${dataDir}/chunks";
          rules_directory = "${dataDir}/rules";
        };
      };

      schema_config.configs = [
        {
          from = schemaFrom;
          store = "tsdb";
          object_store = "filesystem";
          schema = "v13";
          index = {
            prefix = "index_";
            period = "24h";
          };
        }
      ];

      compactor = {
        working_directory = "${dataDir}/compactor";
        retention_enabled = true;
        delete_request_store = "filesystem";
      };

      limits_config = {
        retention_period = retention;
        reject_old_samples = true;
        reject_old_samples_max_age = maxSampleAge;
        max_label_names_per_series = maxLabelsPerSeries;
        ingestion_rate_mb = ingestRateMb;
        ingestion_burst_size_mb = ingestBurstMb;

        # one runaway service would otherwise take the whole global budget and push every
        # other host's logs into rejection
        per_stream_rate_limit = perStreamRateLimit;
        per_stream_rate_limit_burst = perStreamBurst;

        # backstop for the gateway's service.name normalisation, a missed unbounded unit
        # would otherwise open one stream per instance
        max_global_streams_per_user = maxStreams;

        discover_log_levels = true;

        otlp_config.resource_attributes = {
          ignore_defaults = false;
          attributes_config = [
            {
              action = "index_label";
              attributes = [ "host.name" ];
            }
          ];
        };
      };

      analytics.reporting_enabled = false;
    };
  };
}
