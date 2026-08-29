{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    stat
    timeseries
    prom
    ;
in
{
  services.fleetDashboards."telemetry-health" = {
    uid = "telemetry-health";
    title = "Telemetry health";
    tags = [ "fleet" ];
    timezone = "browser";
    schemaVersion = 39;
    refresh = "1m";
    time = { from = "now-6h"; to = "now"; };
    panels = [
      (stat {
        title = "Agents reporting";
        expr = "count(count by (host_name) (otelcol_exporter_sent_log_records_total))";
        x = 0; y = 0;
      })
      (stat {
        title = "Hosts failing to export";
        expr = "count(count by (host_name) (rate(otelcol_exporter_send_failed_log_records_total[10m]) > 0)) or vector(0)";
        x = 6; y = 0;
      })
      (stat {
        title = "Queued items";
        expr = "sum(otelcol_exporter_queue_size)";
        x = 12; y = 0;
      })
      (stat {
        title = "obs memory used";
        expr = ''100 * sum(system_memory_usage_bytes{host_name="obs", state="used"}) / sum(system_memory_usage_bytes{host_name="obs"})'';
        unit = "percent";
        x = 18; y = 0;
      })

      (timeseries {
        title = "Export failures";
        targets = [
          { refId = "A"; expr = "sum by (host_name) (rate(otelcol_exporter_send_failed_log_records_total[5m]))"; legendFormat = "{{host_name}} logs"; datasource = prom; }
          { refId = "B"; expr = "sum by (host_name) (rate(otelcol_exporter_send_failed_metric_points_total[5m]))"; legendFormat = "{{host_name}} metrics"; datasource = prom; }
        ];
        x = 0; y = 4;
      })
      (timeseries {
        title = "Queue depth";
        targets = [ { refId = "A"; expr = "otelcol_exporter_queue_size"; legendFormat = "{{host_name}}"; datasource = prom; } ];
        x = 12; y = 4;
      })

      (timeseries {
        title = "Records delivered";
        targets = [ { refId = "A"; expr = "sum by (host_name) (rate(otelcol_exporter_sent_log_records_total[5m]))"; legendFormat = "{{host_name}}"; datasource = prom; } ];
        x = 0; y = 12;
      })
      (timeseries {
        title = "Receiver refused / failed";
        targets = [
          { refId = "A"; expr = "sum by (host_name) (rate(otelcol_receiver_refused_log_records_total[5m]))"; legendFormat = "{{host_name}} refused"; datasource = prom; }
          { refId = "B"; expr = "sum by (host_name) (rate(otelcol_receiver_failed_log_records_total[5m]))"; legendFormat = "{{host_name}} failed"; datasource = prom; }
        ];
        x = 12; y = 12;
      })

      (timeseries {
        title = "obs memory by state";
        targets = [ { refId = "A"; expr = ''system_memory_usage_bytes{host_name="obs"}''; legendFormat = "{{state}}"; datasource = prom; } ];
        unit = "bytes";
        stack = true;
        x = 0; y = 20;
        w = 24;
      })
    ];
  };
}
