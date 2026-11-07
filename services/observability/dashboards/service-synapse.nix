{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    stat
    timeseries
    alertList
    logs
    promTarget
    ;
in
{
  services.fleetDashboards."service-synapse" = {
    uid = "service-synapse";
    title = "Matrix (Synapse)";
    tags = [ "service" ];
    timezone = "browser";
    refresh = "1m";
    time = { from = "now-6h"; to = "now"; };
    panels = [
      (stat {
        title = "Users";
        expr = "sum(synapse_non_deactivated_user_count)";
        x = 0; y = 0; w = 6;
      })
      (stat {
        title = "Rooms";
        expr = "synapse_notifier_rooms";
        x = 6; y = 0; w = 6;
      })
      (stat {
        title = "Cache hit ratio";
        expr = "sum(rate(synapse_util_caches_cache_hits[5m])) / sum(rate(synapse_util_caches_cache[5m]))";
        unit = "percentunit";
        decimals = 3;
        x = 12; y = 0; w = 6;
      })
      (stat {
        title = "Requests/s";
        expr = "sum(rate(synapse_http_server_requests_received_total[5m]))";
        unit = "reqps";
        decimals = 2;
        x = 18; y = 0; w = 6;
      })

      (alertList {
        title = "Alerts";
        labelFilter = ''{host_name="matrix"}'';
        x = 0;
        y = 4;
        h = 5;
      })

      (timeseries {
        title = "Request rate by servlet";
        targets = [ (promTarget "A" "sum by (servlet) (rate(synapse_http_server_response_time_seconds_count[5m]))" "{{servlet}}") ];
        unit = "reqps";
        x = 0; y = 9;
      })
      (timeseries {
        title = "Mean response time";
        targets = [ (promTarget "A" "sum(rate(synapse_http_server_response_time_seconds_sum[5m])) / sum(rate(synapse_http_server_response_time_seconds_count[5m]))" "mean") ];
        unit = "s";
        x = 12; y = 9;
      })

      (timeseries {
        title = "Federation received";
        targets = [
          (promTarget "A" "sum(rate(synapse_federation_server_received_pdus_total[5m]))" "PDUs")
          (promTarget "B" "sum(rate(synapse_federation_server_received_edus_total[5m]))" "EDUs")
        ];
        x = 0; y = 17;
      })
      (timeseries {
        title = "Database transactions";
        targets = [
          (promTarget "A" "sum(rate(synapse_storage_transaction_time_count_total[5m]))" "transactions/s")
          (promTarget "B" "sum(rate(synapse_storage_query_time_count[5m]))" "queries/s")
        ];
        x = 12; y = 17;
      })

      (timeseries {
        title = "Logins and registrations";
        targets = [
          (promTarget "A" "sum(rate(synapse_user_logins_total[1h]))" "logins")
          (promTarget "B" "sum(rate(synapse_user_registrations_total[1h]))" "registrations")
        ];
        x = 0; y = 25;
      })
      (timeseries {
        title = "Largest caches";
        targets = [ (promTarget "A" "topk(10, synapse_util_caches_cache_size)" "{{name}}") ];
        x = 12; y = 25;
      })

      (logs {
        expr = ''{host_name="matrix", service_name="matrix-synapse.service"}'';
        y = 33;
      })
    ];
  };
}
