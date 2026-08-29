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

  logs =
    {
      title ? "Logs",
      expr,
      x ? 0,
      y,
      w ? 24,
      h ? 12,
    }:
    {
      type = "logs";
      inherit title;
      datasource = loki;
      gridPos = { inherit x y w h; };
      targets = [ { refId = "A"; inherit expr; datasource = loki; } ];
      options = {
        showTime = true;
        sortOrder = "Descending";
        wrapLogMessage = true;
        enableLogDetails = true;
      };
    };

  promTarget = refId: expr: legend: {
    inherit refId expr;
    legendFormat = legend;
    datasource = prom;
  };

  synapse = {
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
        expr = "sum(synapse_util_caches_cache_hits) / sum(synapse_util_caches_cache)";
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

  nextcloud = {
    uid = "service-nextcloud";
    title = "Nextcloud";
    tags = [ "service" ];
    timezone = "browser";
    refresh = "1m";
    time = { from = "now-24h"; to = "now"; };
    panels = [
      (stat {
        title = "Status";
        expr = "nextcloud_up";
        mappings = [
          { type = "value"; options = { "0" = { text = "Down"; color = "red"; index = 0; }; "1" = { text = "Up"; color = "green"; index = 1; }; }; }
        ];
        x = 0; y = 0; w = 6;
      })
      (stat {
        title = "Users";
        expr = "nextcloud_users_total";
        x = 6; y = 0; w = 6;
      })
      (stat {
        title = "Files";
        expr = "nextcloud_files_total";
        x = 12; y = 0; w = 6;
      })
      (stat {
        title = "Free space";
        expr = "nextcloud_free_space_bytes";
        unit = "bytes";
        x = 18; y = 0; w = 6;
      })

      (alertList {
        title = "Alerts";
        labelFilter = ''{host_name="cloud"}'';
        x = 0;
        y = 4;
        h = 5;
      })

      (timeseries {
        title = "Active users";
        targets = [
          (promTarget "A" "nextcloud_active_users_hourly_total" "hourly")
          (promTarget "B" "nextcloud_active_users_daily_total" "daily")
        ];
        x = 0; y = 9;
      })
      (timeseries {
        title = "Shares by type";
        targets = [ (promTarget "A" "nextcloud_shares_total" "{{type}}") ];
        x = 12; y = 9;
      })

      (timeseries {
        title = "Database size";
        targets = [ (promTarget "A" "nextcloud_database_size_bytes" "database") ];
        unit = "bytes";
        x = 0; y = 17;
      })
      (timeseries {
        title = "Free space";
        targets = [ (promTarget "A" "nextcloud_free_space_bytes" "free") ];
        unit = "bytes";
        x = 12; y = 17;
      })

      (timeseries {
        title = "nginx requests on cloud";
        targets = [ (promTarget "A" ''sum(rate(nginx_http_requests_total{host_name="cloud"}[5m]))'' "requests/s") ];
        unit = "reqps";
        x = 0; y = 25;
      })
      (timeseries {
        title = "PHP-FPM log volume";
        targets = [ {
          refId = "A";
          expr = ''sum by (service_name) (rate({host_name="cloud", service_name=~"phpfpm-nextcloud.service|nextcloud-cron.service"}[5m]))'';
          legendFormat = "{{service_name}}";
          datasource = loki;
        } ];
        ds = loki;
        x = 12; y = 25;
      })

      (logs {
        expr = ''{host_name="cloud", service_name=~"phpfpm-nextcloud.service|nextcloud-cron.service|nextcloud-setup.service|nextcloud-update-db.service|nextcloud-update-plugins.service"}'';
        y = 33;
      })
    ];
  };

  immich = {
    uid = "service-immich";
    title = "Immich";
    tags = [ "service" ];
    timezone = "browser";
    refresh = "1m";
    time = { from = "now-24h"; to = "now"; };
    panels = [
      (stat {
        title = "API memory";
        expr = ''sum(process_memory_usage{job="immich-api"})'';
        unit = "bytes";
        x = 0; y = 0; w = 6;
      })
      (stat {
        title = "Jobs memory";
        expr = ''sum(process_memory_usage{job="immich-jobs"})'';
        unit = "bytes";
        x = 6; y = 0; w = 6;
      })
      (stat {
        title = "Video encode failures";
        expr = "sum(immich_jobs_asset_encode_video_failed_total)";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "red"; value = 1; } ]; };
        x = 12; y = 0; w = 6;
      })
      (stat {
        title = "Thumbnail failures";
        expr = "sum(immich_jobs_asset_generate_thumbnails_failed_total)";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "red"; value = 1; } ]; };
        x = 18; y = 0; w = 6;
      })

      (alertList {
        title = "Alerts";
        labelFilter = ''{host_name="cloud"}'';
        x = 0;
        y = 4;
        h = 5;
      })

      # PromQL cannot rate() across a __name__ regex: rate drops __name__, so the
      # remaining labels collide and the query errors. Each job is named explicitly.
      (timeseries {
        title = "Job throughput";
        targets = [
          (promTarget "A" "sum(rate(immich_jobs_ocr_success_total[15m]))" "ocr")
          (promTarget "B" "sum(rate(immich_jobs_facial_recognition_success_total[15m]))" "facial recognition")
          (promTarget "C" "sum(rate(immich_jobs_smart_search_success_total[15m]))" "smart search")
          (promTarget "D" "sum(rate(immich_jobs_asset_detect_faces_success_total[15m]))" "detect faces")
          (promTarget "E" "sum(rate(immich_jobs_asset_detect_duplicates_success_total[15m]))" "detect duplicates")
          (promTarget "F" "sum(rate(immich_jobs_sidecar_check_success_total[15m]))" "sidecar check")
        ];
        unit = "ops";
        x = 0; y = 9;
      })
      (timeseries {
        title = "Job failures";
        targets = [
          (promTarget "A" "sum(rate(immich_jobs_asset_encode_video_failed_total[1h]))" "encode video")
          (promTarget "B" "sum(rate(immich_jobs_asset_generate_thumbnails_failed_total[1h]))" "generate thumbnails")
          (promTarget "C" "sum(rate(immich_jobs_ocr_failed_total[1h]))" "ocr")
          (promTarget "D" "sum(rate(immich_jobs_asset_extract_metadata_failed_total[1h]))" "extract metadata")
          (promTarget "E" "sum(rate(immich_jobs_asset_detect_faces_failed_total[1h]))" "detect faces")
        ];
        unit = "ops";
        x = 12; y = 9;
      })

      (timeseries {
        title = "Process CPU";
        targets = [ (promTarget "A" ''process_cpu_utilization{job=~"immich-.*"}'' "{{job}}") ];
        unit = "percentunit";
        x = 0; y = 17;
      })
      (timeseries {
        title = "Process memory";
        targets = [ (promTarget "A" ''process_memory_usage{job=~"immich-.*"}'' "{{job}}") ];
        unit = "bytes";
        x = 12; y = 17;
      })

      (timeseries {
        title = "Skipped jobs";
        targets = [
          (promTarget "A" "sum(rate(immich_jobs_facial_recognition_skipped_total[15m]))" "facial recognition")
          (promTarget "B" "sum(rate(immich_jobs_storage_template_migration_single_skipped_total[15m]))" "storage template migration")
        ];
        unit = "ops";
        x = 0; y = 25;
      })
      (timeseries {
        title = "Container log volume";
        targets = [ {
          refId = "A";
          expr = ''sum(rate({host_name="cloud", service_name="immich-compose.service"}[5m]))'';
          legendFormat = "lines/s";
          datasource = loki;
        } ];
        ds = loki;
        x = 12; y = 25;
      })

      (logs {
        expr = ''{host_name="cloud", service_name="immich-compose.service"}'';
        y = 33;
      })
    ];
  };

  miniflux = {
    uid = "service-miniflux";
    title = "Miniflux";
    tags = [ "service" ];
    timezone = "browser";
    refresh = "1m";
    time = { from = "now-24h"; to = "now"; };
    panels = [
      (stat {
        title = "Feeds";
        expr = "sum(miniflux_feeds)";
        x = 0; y = 0; w = 6;
      })
      (stat {
        title = "Broken feeds";
        expr = "sum(miniflux_broken_feeds)";
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "red"; value = 1; } ]; };
        x = 6; y = 0; w = 6;
      })
      (stat {
        title = "Entries";
        expr = "sum(miniflux_entries)";
        x = 12; y = 0; w = 6;
      })
      (stat {
        title = "Users";
        expr = "sum(miniflux_users)";
        x = 18; y = 0; w = 6;
      })

      (alertList {
        title = "Alerts";
        labelFilter = ''{host_name="heap"}'';
        x = 0;
        y = 4;
        h = 5;
      })

      (timeseries {
        title = "Entries by status";
        targets = [ (promTarget "A" "miniflux_entries" "{{status}}") ];
        x = 0; y = 9;
      })
      (timeseries {
        title = "Feeds";
        targets = [
          (promTarget "A" "sum(miniflux_feeds)" "total")
          (promTarget "B" "sum(miniflux_broken_feeds)" "broken")
        ];
        x = 12; y = 9;
      })

      (timeseries {
        title = "Database connections";
        targets = [
          (promTarget "A" "miniflux_db_open_connections" "open")
          (promTarget "B" "miniflux_db_connections_in_use" "in use")
          (promTarget "C" "miniflux_db_connections_idle" "idle")
        ];
        x = 0; y = 17;
      })
      (timeseries {
        title = "Log volume";
        targets = [ {
          refId = "A";
          expr = ''sum(rate({host_name="heap", service_name="miniflux.service"}[5m]))'';
          legendFormat = "lines/s";
          datasource = loki;
        } ];
        ds = loki;
        x = 12; y = 17;
      })

      (logs {
        expr = ''{host_name="heap", service_name="miniflux.service"}'';
        y = 25;
      })
    ];
  };


  lokiTarget = refId: expr: legend: {
    inherit refId expr;
    legendFormat = legend;
    datasource = loki;
  };

  nginx = {
    uid = "service-nginx";
    title = "nginx";
    tags = [ "service" ];
    timezone = "browser";
    refresh = "1m";
    time = { from = "now-6h"; to = "now"; };
    panels = [
      (stat {
        title = "Requests/s";
        expr = "sum(rate(nginx_http_requests_total[5m]))";
        unit = "reqps";
        decimals = 2;
        x = 0; y = 0; w = 6;
      })
      (stat {
        title = "Active connections";
        expr = "sum(nginx_connections_active)";
        x = 6; y = 0; w = 6;
      })
      (stat {
        title = "Instances up";
        expr = "sum(nginx_up)";
        x = 12; y = 0; w = 6;
      })
      (stat {
        title = "Failed requests/s";
        expr = ''sum(rate({service_name="nginx-access"} | json | status >= 400 [5m]))'';
        ds = loki;
        unit = "reqps";
        decimals = 2;
        thresholds = { mode = "absolute"; steps = [ { color = "green"; value = null; } { color = "yellow"; value = 1; } { color = "red"; value = 5; } ]; };
        x = 18; y = 0; w = 6;
      })

      (alertList {
        title = "Alerts";
        x = 0;
        y = 4;
        h = 5;
      })

      (timeseries {
        title = "Request rate by host";
        targets = [ (promTarget "A" "sum by (host_name) (rate(nginx_http_requests_total[5m]))" "{{host_name}}") ];
        unit = "reqps";
        x = 0; y = 9;
      })
      (timeseries {
        title = "HTTP status codes";
        targets = [ (lokiTarget "A" ''sum by (status) (rate({service_name="nginx-access"} | json [5m]))'' "{{status}}") ];
        ds = loki;
        unit = "reqps";
        stack = true;
        x = 12; y = 9;
      })

      (timeseries {
        title = "Response time";
        targets = [
          (lokiTarget "A" ''quantile_over_time(0.99, {service_name="nginx-access"} | json | unwrap request_time [5m]) by (host_name)'' "p99 {{host_name}}")
          (lokiTarget "B" ''quantile_over_time(0.95, {service_name="nginx-access"} | json | unwrap request_time [5m]) by (host_name)'' "p95 {{host_name}}")
          (lokiTarget "C" ''avg_over_time({service_name="nginx-access"} | json | unwrap request_time [5m]) by (host_name)'' "avg {{host_name}}")
        ];
        ds = loki;
        unit = "s";
        x = 12; y = 17;
      })
      (timeseries {
        title = "Requests by vhost";
        targets = [ (lokiTarget "A" ''topk(10, sum by (host) (rate({service_name="nginx-access"} | json [5m])))'' "{{host}}") ];
        ds = loki;
        unit = "reqps";
        x = 0; y = 17;
      })

      (timeseries {
        title = "Connection states";
        targets = [
          (promTarget "A" "sum(nginx_connections_active)" "active")
          (promTarget "B" "sum(nginx_connections_reading)" "reading")
          (promTarget "C" "sum(nginx_connections_writing)" "writing")
          (promTarget "D" "sum(nginx_connections_waiting)" "waiting")
        ];
        x = 0; y = 25;
      })
      (timeseries {
        title = "Failed requests by status";
        targets = [ (lokiTarget "A" ''sum by (status) (rate({service_name="nginx-access"} | json | status >= 400 [5m]))'' "{{status}}") ];
        ds = loki;
        unit = "reqps";
        x = 12; y = 25;
      })

      (timeseries {
        title = "Bytes served";
        targets = [ (lokiTarget "A" ''sum(rate({service_name="nginx-access"} | json | unwrap bytes [5m])) by (host_name)'' "{{host_name}}") ];
        ds = loki;
        unit = "Bps";
        x = 0; y = 33;
      })
      (timeseries {
        title = "Top failing URIs";
        targets = [ (lokiTarget "A" ''topk(10, sum by (uri) (count_over_time({service_name="nginx-access"} | json | status >= 400 [30m])))'' "{{uri}}") ];
        ds = loki;
        x = 12; y = 33;
      })

      (timeseries {
        title = "Top clients by failed requests";
        targets = [ (lokiTarget "A" ''topk(10, sum by (remote_addr) (count_over_time({service_name="nginx-access"} | json | status >= 400 [30m])))'' "{{remote_addr}}") ];
        ds = loki;
        x = 0; y = 41;
      })
      (timeseries {
        title = "Requests by method";
        targets = [ (lokiTarget "A" ''sum by (method) (rate({service_name="nginx-access"} | json [5m]))'' "{{method}}") ];
        ds = loki;
        unit = "reqps";
        x = 12; y = 41;
      })

      (logs {
        title = "Failed requests";
        expr = ''{service_name="nginx-access"} | json | status >= 400 | line_format `{{printf "%-3s" .status}} {{printf "%-6s" .method}} {{.host}}{{.uri}}  ·  {{.remote_addr}}  ·  {{.request_time}}s  ·  {{.bytes}}B  ·  {{.host_name}}`'';
        y = 49;
      })
    ];
  };
  dashboards = {
    "fleet-overview" = fleetOverview;
    "telemetry-health" = telemetryHealth;
    "host-detail" = hostDetail;
    "service-synapse" = synapse;
    "service-nextcloud" = nextcloud;
    "service-immich" = immich;
    "service-miniflux" = miniflux;
    "service-nginx" = nginx;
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
