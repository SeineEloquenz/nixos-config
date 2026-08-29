{ lib, pkgs, ... }:

let
  prom = { type = "prometheus"; uid = "prometheus"; };
  loki = { type = "loki"; uid = "loki"; };

  fsFilter = ''{state="used", type=~"ext4|vfat"}'';
  fsTotal = ''{type=~"ext4|vfat"}'';

  target = expr: {
    refId = "A";
    inherit expr;
    instant = true;
    datasource = prom;
  };

  stat =
    {
      title,
      expr,
      x,
      y,
      w ? 6,
      h ? 4,
      unit ? "none",
      ds ? prom,
      decimals ? 0,
      mappings ? [ ],
      thresholds ? null,
    }:
    {
      type = "stat";
      inherit title;
      datasource = ds;
      gridPos = { inherit x y w h; };
      targets = [ ((target expr) // { datasource = ds; }) ];
      fieldConfig = {
        defaults = {
          inherit unit decimals mappings;
        } // lib.optionalAttrs (thresholds != null) { inherit thresholds; };
        overrides = [ ];
      };
      options = {
        reduceOptions = { calcs = [ "lastNotNull" ]; };
        graphMode = "none";
      };
    };

  timeseries =
    {
      title,
      targets,
      x,
      y,
      w ? 12,
      h ? 8,
      unit ? "short",
      ds ? prom,
      stack ? false,
    }:
    {
      type = "timeseries";
      inherit title targets;
      datasource = ds;
      gridPos = { inherit x y w h; };
      fieldConfig = {
        defaults = {
          inherit unit;
          custom = {
            fillOpacity = if stack then 40 else 10;
            stacking.mode = if stack then "normal" else "none";
          };
        };
        overrides = [ ];
      };
      options.legend = {
        displayMode = "table";
        placement = "right";
        calcs = [ "lastNotNull" "max" ];
      };
    };


  # reads unified-alerting state directly, so it needs no datasource query
  alertList =
    {
      title,
      x,
      y,
      w ? 24,
      h ? 6,
      labelFilter ? "",
    }:
    {
      type = "alertlist";
      inherit title;
      gridPos = { inherit x y w h; };
      options = {
        viewMode = "list";
        groupMode = "default";
        maxItems = 20;
        sortOrder = 3;
        alertInstanceLabelFilter = labelFilter;
        stateFilter = {
          firing = true;
          pending = true;
          error = true;
          noData = false;
          normal = false;
        };
      };
    };

  fleetOverview = {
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

  telemetryHealth = {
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

  hostDetail = {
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

  dashboards = {
    "fleet-overview" = fleetOverview;
    "telemetry-health" = telemetryHealth;
    "host-detail" = hostDetail;
  };

  dashboardDir = pkgs.runCommand "grafana-dashboards" { } (
    "mkdir -p $out\n"
    + lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: dash:
        "cp ${pkgs.writeText "${name}.json" (builtins.toJSON dash)} $out/${name}.json"
      ) dashboards
    )
  );
in
{
  services.grafana.provision.dashboards.settings = {
    apiVersion = 1;
    providers = [
      {
        name = "fleet";
        orgId = 1;
        folder = "Fleet";
        type = "file";
        disableDeletion = true;
        allowUiUpdates = false;
        options.path = dashboardDir;
      }
    ];
  };
}
