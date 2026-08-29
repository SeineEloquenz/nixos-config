{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    stat
    timeseries
    alertList
    prom
    loki
    ;
in
{
  services.fleetDashboards."host-detail" = {
    uid = "host-detail";
    title = "Host detail";
    tags = [ "fleet" ];
    timezone = "browser";
    schemaVersion = 39;
    refresh = "1m";
    time = { from = "now-6h"; to = "now"; };
    templating.list = [
      {
        name = "host";
        label = "Host";
        type = "query";
        datasource = prom;
        query = "label_values(system_cpu_load_average_1m, host_name)";
        refresh = 1;
        includeAll = false;
        multi = false;
        sort = 1;
      }
    ];
    panels = [
      (stat {
        title = "System state";
        expr = ''node_systemd_system_running{host_name="$host"}'';
        mappings = [ {
          type = "value";
          options = {
            "0" = { text = "degraded"; color = "red"; index = 0; };
            "1" = { text = "running"; color = "green"; index = 1; };
          };
        } ];
        x = 0; y = 0;
      })
      (stat {
        title = "Failed units";
        expr = ''count(node_systemd_unit_state{host_name="$host", state="failed", name!~"serial-getty@.*|user@.*|sshd@.*"} == 1) or vector(0)'';
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "red"; value = 1; } ]; };
        x = 6; y = 0;
      })
      (stat {
        title = "Memory used";
        expr = ''100 * sum(system_memory_usage_bytes{host_name="$host", state="used"}) / sum(system_memory_usage_bytes{host_name="$host"})'';
        unit = "percent";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "yellow"; value = 80; } { color = "red"; value = 90; } ]; };
        x = 12; y = 0;
      })
      (stat {
        title = "Worst filesystem";
        expr = ''max(100 * sum by (mountpoint) (system_filesystem_usage_bytes{host_name="$host", state="used", type=~"ext4|vfat"}) / sum by (mountpoint) (system_filesystem_usage_bytes{host_name="$host", type=~"ext4|vfat"}))'';
        unit = "percent";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "yellow"; value = 75; } { color = "red"; value = 85; } ]; };
        x = 18; y = 0;
      })

      (alertList {
        title = "Alerts for $host";
        labelFilter = ''{host_name="$host"}'';
        x = 0; y = 4;
      })

      (timeseries {
        title = "Load average";
        targets = [
          { refId = "A"; expr = ''system_cpu_load_average_1m{host_name="$host"}''; legendFormat = "1m"; datasource = prom; }
          { refId = "B"; expr = ''system_cpu_load_average_5m{host_name="$host"}''; legendFormat = "5m"; datasource = prom; }
          { refId = "C"; expr = ''system_cpu_load_average_15m{host_name="$host"}''; legendFormat = "15m"; datasource = prom; }
        ];
        x = 0; y = 10;
      })
      (timeseries {
        title = "Memory by state";
        targets = [ { refId = "A"; expr = ''system_memory_usage_bytes{host_name="$host"}''; legendFormat = "{{state}}"; datasource = prom; } ];
        unit = "bytes";
        stack = true;
        x = 12; y = 10;
      })

      (timeseries {
        title = "Filesystem used";
        targets = [ {
          refId = "A";
          expr = ''100 * sum by (mountpoint) (system_filesystem_usage_bytes{host_name="$host", state="used", type=~"ext4|vfat"}) / sum by (mountpoint) (system_filesystem_usage_bytes{host_name="$host", type=~"ext4|vfat"})'';
          legendFormat = "{{mountpoint}}";
          datasource = prom;
        } ];
        unit = "percent";
        x = 0; y = 18;
      })
      (timeseries {
        title = "Network throughput";
        targets = [ { refId = "A"; expr = ''sum by (direction) (rate(system_network_io_bytes_total{host_name="$host"}[5m]))''; legendFormat = "{{direction}}"; datasource = prom; } ];
        unit = "Bps";
        x = 12; y = 18;
      })

      (timeseries {
        title = "Database connections";
        targets = [
          { refId = "A"; expr = ''sum by (state) (pg_stat_activity_count{host_name="$host"})''; legendFormat = "postgres {{state}}"; datasource = prom; }
          { refId = "B"; expr = ''mysql_global_status_threads_connected{host_name="$host"}''; legendFormat = "mysql connected"; datasource = prom; }
        ];
        x = 0; y = 26;
      })
      (timeseries {
        title = "Log lines by unit";
        targets = [ { refId = "A"; expr = ''topk(10, sum by (service_name) (rate({host_name="$host"}[5m])))''; legendFormat = "{{service_name}}"; datasource = loki; } ];
        ds = loki;
        stack = true;
        x = 12; y = 26;
      })

      {
        type = "logs";
        title = "Logs";
        datasource = loki;
        gridPos = { x = 0; y = 34; w = 24; h = 12; };
        targets = [ { refId = "A"; expr = ''{host_name="$host"}''; datasource = loki; } ];
        options = {
          showTime = true;
          sortOrder = "Descending";
          wrapLogMessage = true;
          enableLogDetails = true;
        };
      }
    ];
  };
}
