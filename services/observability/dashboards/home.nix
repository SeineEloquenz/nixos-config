{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    table
    tableTarget
    alertList
    logs
    prom
    loki
    fsFilter
    fsTotal
    ;

  unitFilter = ''name!~"serial-getty@.*|user@.*|sshd@.*"'';

  withoutLoginNoise = ''service_name!~"sshd@|user@"'';

  percent = warn: crit: [
    { id = "unit"; value = "percent"; }
    { id = "min"; value = 0; }
    { id = "max"; value = 100; }
    { id = "decimals"; value = 0; }
    {
      id = "thresholds";
      value = {
        mode = "absolute";
        steps = [
          { color = "green"; value = null; }
          { color = "yellow"; value = warn; }
          { color = "red"; value = crit; }
        ];
      };
    }
    { id = "custom.cellOptions"; value = { type = "gauge"; mode = "gradient"; }; }
  ];

  column = name: properties: { matcher = { id = "byName"; options = name; }; inherit properties; };
in
{
  services.fleetDashboards."home" = {
    uid = "home";
    title = "Home";
    tags = [ "fleet" ];
    timezone = "browser";
    schemaVersion = 39;
    refresh = "1m";
    time = { from = "now-1h"; to = "now"; };
    panels = [
      (alertList {
        title = "Needs attention";
        x = 0; y = 0; w = 16; h = 8;
      })

      {
        type = "dashlist";
        title = "Dashboards";
        gridPos = { x = 16; y = 0; w = 8; h = 8; };
        options = {
          showStarred = false;
          showRecentlyViewed = false;
          showSearch = true;
          showHeadings = false;
          maxItems = 30;
          query = "";
          tags = [ ];
        };
      }

      (table {
        title = "Fleet status";
        x = 0; y = 8; w = 24; h = 13;
        targets = [
          (tableTarget "A" "max by (host_name) (node_systemd_system_running)")
          (tableTarget "B" ''sum by (host_name) (node_systemd_unit_state{state="failed", ${unitFilter}})'')
          (tableTarget "C" "sum by (host_name) (system_cpu_load_average_1m)")
          (tableTarget "D" ''100 * sum by (host_name) (system_memory_usage_bytes{state="used"}) / sum by (host_name) (system_memory_usage_bytes)'')
          (tableTarget "E" "max by (host_name) (100 * sum by (host_name, mountpoint) (system_filesystem_usage_bytes${fsFilter}) / sum by (host_name, mountpoint) (system_filesystem_usage_bytes${fsTotal}))")
          (tableTarget "F" "max by (host_name) (otelcol_process_uptime_total)")
        ];
        transformations = [
          { id = "joinByField"; options = { byField = "host_name"; mode = "outer"; }; }
          {
            id = "organize";
            options = {
              excludeByName = { Time = true; };
              renameByName = {
                host_name = "Host";
                "Value #A" = "State";
                "Value #B" = "Failed units";
                "Value #C" = "Load 1m";
                "Value #D" = "Memory";
                "Value #E" = "Disk";
                "Value #F" = "Agent uptime";
              };
              indexByName = {
                host_name = 0;
                "Value #A" = 1;
                "Value #B" = 2;
                "Value #C" = 3;
                "Value #D" = 4;
                "Value #E" = 5;
                "Value #F" = 6;
              };
            };
          }
          { id = "sortBy"; options = { fields = { }; sort = [ { field = "Host"; desc = false; } ]; }; }
        ];
        overrides = [
          (column "Host" [ {
            id = "links";
            value = [ { title = "Host detail"; url = "/d/host-detail?var-host=\${__value.text}&\${__url_time_range}"; } ];
          } ])
          (column "State" [
            {
              id = "mappings";
              value = [ {
                type = "value";
                options = {
                  "0" = { text = "degraded"; color = "red"; index = 0; };
                  "1" = { text = "running"; color = "green"; index = 1; };
                };
              } ];
            }
            { id = "custom.cellOptions"; value = { type = "color-text"; }; }
          ])
          (column "Failed units" [
            {
              id = "thresholds";
              value = {
                mode = "absolute";
                steps = [ { color = "green"; value = null; } { color = "red"; value = 1; } ];
              };
            }
            { id = "custom.cellOptions"; value = { type = "color-background"; mode = "basic"; }; }
          ])
          (column "Load 1m" [ { id = "decimals"; value = 2; } ])
          (column "Memory" (percent 80 90))
          (column "Disk" (percent 75 85))
          (column "Agent uptime" [ { id = "unit"; value = "s"; } { id = "decimals"; value = 0; } ])
        ];
      })

      (table {
        title = "Error sources, last hour";
        ds = loki;
        x = 0; y = 21; w = 9; h = 10;
        targets = [
          ((tableTarget "A" ''topk(8, sum by (host_name, service_name) (count_over_time({host_name=~".+", ${withoutLoginNoise}} | detected_level="error" [1h])))'')
            // { queryType = "instant"; })
        ];
        transformations = [
          {
            id = "organize";
            options = {
              excludeByName = { Time = true; };
              renameByName = {
                host_name = "Host";
                service_name = "Service";
                Value = "Errors";
                "Value #A" = "Errors";
              };
              indexByName = { host_name = 0; service_name = 1; Value = 2; };
            };
          }
          { id = "sortBy"; options = { fields = { }; sort = [ { field = "Errors"; desc = true; } ]; }; }
        ];
        overrides = [
          (column "Errors" [
            { id = "unit"; value = "short"; }
            { id = "decimals"; value = 0; }
            { id = "min"; value = 0; }
            { id = "color"; value = { mode = "fixed"; fixedColor = "orange"; }; }
            { id = "custom.cellOptions"; value = { type = "gauge"; mode = "gradient"; }; }
          ])
        ];
      })

      (logs {
        title = "Recent errors";
        expr = ''{host_name=~".+", ${withoutLoginNoise}} | detected_level="error" | line_format `{{.host_name}} · {{.service_name}} · {{__line__}}`'';
        x = 9; y = 21; w = 15; h = 10;
      })
    ];
  };
}
