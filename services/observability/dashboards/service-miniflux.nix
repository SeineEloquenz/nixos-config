{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    stat
    timeseries
    alertList
    logs
    promTarget
    loki
    ;
in
{
  services.fleetDashboards."service-miniflux" = {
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
}
