{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    stat
    timeseries
    alertList
    promTarget
    logs
    lokiTarget
    loki
    ;

  host = "heap";

  stream = ''{host_name="${host}", service_name="quits-server.service"}'';

  quantile = q: metric: "histogram_quantile(${q}, sum by (le) (rate(${metric}[5m])))";
in
{
  services.fleetDashboards."service-quits" = {
    uid = "service-quits";
    title = "Quits";
    tags = [ "service" ];
    timezone = "browser";
    refresh = "1m";
    time = { from = "now-24h"; to = "now"; };
    panels = [
      (stat {
        title = "Groups";
        expr = "max(quits_groups)";
        x = 0; y = 0; w = 4;
      })
      (stat {
        title = "Records";
        expr = "max(quits_records)";
        x = 4; y = 0; w = 4;
      })
      (stat {
        title = "Group capacity";
        expr = ''max(quits_groups) / max(quits_max_groups > 0)'';
        unit = "percentunit";
        decimals = 1;
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "yellow"; value = 0.8; } { color = "red"; value = 0.95; } ]; };
        x = 8; y = 0; w = 4;
      })
      (stat {
        title = "Requests/s";
        expr = "sum(rate(quits_http_requests_total[5m]))";
        unit = "reqps";
        decimals = 2;
        x = 12; y = 0; w = 6;
      })
      (stat {
        title = "Server error rate";
        expr = ''sum(rate(quits_http_requests_total{status=~"5..", status!="507"}[5m])) / sum(rate(quits_http_requests_total[5m]))'';
        unit = "percentunit";
        decimals = 2;
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "red"; value = 0.05; } ]; };
        x = 18; y = 0; w = 6;
      })

      (alertList {
        title = "Alerts";
        labelFilter = ''{host_name="${host}"}'';
        x = 0;
        y = 4;
        h = 5;
      })

      (timeseries {
        title = "Request rate by route and status";
        targets = [
          (promTarget "A" ''sum by (route, status) (rate(quits_http_requests_total[5m]))'' "{{route}} {{status}}")
        ];
        unit = "reqps";
        x = 0; y = 9;
      })
      (timeseries {
        title = "Request latency";
        targets = [
          (promTarget "A" (quantile "0.5" "quits_http_request_duration_seconds_bucket") "p50")
          (promTarget "B" (quantile "0.95" "quits_http_request_duration_seconds_bucket") "p95")
          (promTarget "C" (quantile "0.99" "quits_http_request_duration_seconds_bucket") "p99")
        ];
        unit = "s";
        x = 12; y = 9;
      })

      (timeseries {
        title = "Sync traffic by client version";
        targets = [
          (promTarget "A" ''sum by (version) (rate(quits_client_requests_total[5m]))'' "{{version}}")
        ];
        unit = "reqps";
        stack = true;
        x = 0; y = 17;
        w = 24;
      })

      (timeseries {
        title = "Records applied and rejected";
        targets = [
          (promTarget "A" ''sum(rate(quits_records_applied_total[5m]))'' "applied")
          (promTarget "B" ''sum by (reason) (rate(quits_records_rejected_total[5m]))'' "rejected: {{reason}}")
        ];
        unit = "reqps";
        x = 0; y = 25;
      })
      (timeseries {
        title = "Batch sizes";
        targets = [
          (promTarget "A" (quantile "0.95" "quits_push_batch_records_bucket") "push p95")
          (promTarget "B" (quantile "0.5" "quits_push_batch_records_bucket") "push p50")
          (promTarget "C" (quantile "0.95" "quits_pull_records_bucket") "pull p95")
          (promTarget "D" (quantile "0.5" "quits_pull_records_bucket") "pull p50")
        ];
        x = 12; y = 25;
      })

      (timeseries {
        title = "Records stored";
        targets = [
          (promTarget "A" "max(quits_records)" "total")
          (promTarget "B" "max(quits_group_records_max)" "largest group")
          (promTarget "C" "max(quits_max_records_per_group > 0)" "per-group limit")
        ];
        x = 0; y = 33;
      })
      (timeseries {
        title = "Storage";
        targets = [
          (promTarget "A" "max(quits_db_size_bytes)" "database file")
          (promTarget "B" "max(quits_storage_payload_bytes)" "payloads")
        ];
        unit = "bytes";
        x = 12; y = 33;
      })

      (timeseries {
        title = "Reaper";
        targets = [
          (promTarget "A" ''sum by (rule) (increase(quits_reaper_groups_removed_total[1h]))'' "removed: {{rule}}")
          (promTarget "B" ''sum by (outcome) (increase(quits_reaper_runs_total[1h]))'' "runs: {{outcome}}")
        ];
        x = 0; y = 41;
      })
      (timeseries {
        title = "Database connections";
        targets = [
          (promTarget "A" ''sum by (state) (quits_db_connections)'' "{{state}}")
        ];
        x = 12; y = 41;
      })

      (timeseries {
        title = "Log volume";
        targets = [ (lokiTarget "A" ''sum(rate(${stream}[5m]))'' "lines/s") ];
        ds = loki;
        x = 0; y = 49;
      })
      (timeseries {
        title = "Log rate by level";
        targets = [ (lokiTarget "A" ''sum by (detected_level) (rate(${stream}[5m]))'' "{{detected_level}}") ];
        ds = loki;
        x = 12; y = 49;
      })

      (logs {
        expr = stream;
        y = 57;
      })
    ];
  };
}
