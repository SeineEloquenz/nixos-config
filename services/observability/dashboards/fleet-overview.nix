{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    stat
    timeseries
    alertList
    prom
    loki
    fsFilter
    fsTotal
    ;
in
{
  services.fleetDashboards."fleet-overview" = {
    uid = "fleet-overview";
    title = "Fleet overview";
    tags = [ "fleet" ];
    timezone = "browser";
    schemaVersion = 39;
    refresh = "1m";
    time = { from = "now-6h"; to = "now"; };
    panels = [
      (stat {
        title = "Hosts reporting";
        expr = "count(count by (host_name) (otelcol_process_uptime_total))";
        x = 0; y = 0; w = 4;
      })
      (stat {
        title = "Degraded hosts";
        expr = "count(node_systemd_system_running == 0) or vector(0)";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "red"; value = 1; } ]; };
        x = 4; y = 0; w = 4;
      })
      (stat {
        title = "Failed units";
        expr = ''count(node_systemd_unit_state{state="failed", name!~"serial-getty@.*|user@.*|sshd@.*"} == 1) or vector(0)'';
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "red"; value = 1; } ]; };
        x = 8; y = 0; w = 4;
      })
      (stat {
        title = "Worst filesystem";
        expr = "max(100 * sum by (host_name, mountpoint) (system_filesystem_usage_bytes${fsFilter}) / sum by (host_name, mountpoint) (system_filesystem_usage_bytes${fsTotal}))";
        unit = "percent";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "yellow"; value = 75; } { color = "red"; value = 85; } ]; };
        x = 12; y = 0; w = 4;
      })
      (stat {
        title = "Highest memory use";
        expr = ''max(100 * sum by (host_name) (system_memory_usage_bytes{state="used"}) / sum by (host_name) (system_memory_usage_bytes))'';
        unit = "percent";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "yellow"; value = 80; } { color = "red"; value = 90; } ]; };
        x = 16; y = 0; w = 4;
      })
      (stat {
        title = "Log lines/sec";
        expr = ''sum(rate({host_name=~".+"}[5m]))'';
        ds = loki;
        decimals = 1;
        x = 20; y = 0; w = 4;
      })

      (alertList {
        title = "Firing alerts";
        x = 0; y = 4;
      })

      {
        type = "table";
        title = "Failed units";
        datasource = prom;
        gridPos = { x = 0; y = 10; w = 12; h = 7; };
        targets = [ {
          refId = "A";
          expr = ''node_systemd_unit_state{state="failed", name!~"serial-getty@.*|user@.*|sshd@.*"} == 1'';
          instant = true;
          format = "table";
          datasource = prom;
        } ];
        transformations = [
          {
            id = "organize";
            options.excludeByName = {
              Time = true;
              Value = true;
              __name__ = true;
              instance = true;
              job = true;
              state = true;
              os_type = true;
              otel_scope_name = true;
              otel_scope_version = true;
              otel_scope_schema_url = true;
              type = true;
            };
          }
        ];
      }

      (timeseries {
        title = "Error-level lines by host";
        targets = [ {
          refId = "A";
          expr = ''sum by (host_name) (rate({host_name=~".+"} | detected_level="error" [5m]))'';
          legendFormat = "{{host_name}}";
          datasource = loki;
        } ];
        ds = loki;
        x = 12; y = 10; h = 7;
      })

      (timeseries {
        title = "Load average (1m)";
        targets = [ { refId = "A"; expr = "system_cpu_load_average_1m"; legendFormat = "{{host_name}}"; datasource = prom; } ];
        x = 0; y = 17;
      })
      (timeseries {
        title = "Memory used";
        targets = [ {
          refId = "A";
          expr = ''100 * sum by (host_name) (system_memory_usage_bytes{state="used"}) / sum by (host_name) (system_memory_usage_bytes)'';
          legendFormat = "{{host_name}}";
          datasource = prom;
        } ];
        unit = "percent";
        x = 12; y = 17;
      })

      (timeseries {
        title = "Filesystem used";
        targets = [ {
          refId = "A";
          expr = "100 * sum by (host_name, mountpoint) (system_filesystem_usage_bytes${fsFilter}) / sum by (host_name, mountpoint) (system_filesystem_usage_bytes${fsTotal})";
          legendFormat = "{{host_name}} {{mountpoint}}";
          datasource = prom;
        } ];
        unit = "percent";
        x = 0; y = 25;
      })
      (timeseries {
        title = "Log volume by host";
        targets = [ { refId = "A"; expr = ''sum by (host_name) (rate({host_name=~".+"}[5m]))''; legendFormat = "{{host_name}}"; datasource = loki; } ];
        ds = loki;
        stack = true;
        x = 12; y = 25;
      })
    ];
  };
}
