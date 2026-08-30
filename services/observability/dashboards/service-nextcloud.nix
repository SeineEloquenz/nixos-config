{ dashboardLib, ... }:

let
  inherit (dashboardLib)
    stat
    timeseries
    alertList
    logs
    promTarget
    lokiTarget
    loki
    ;
in
{
  services.fleetDashboards."service-nextcloud" = {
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

      # cloud's nginx also fronts immich, so this has to filter on the vhost rather than count every request the host serves
      (timeseries {
        title = "nginx requests";
        targets = [ (lokiTarget "A" ''sum by (status) (rate({service_name="nginx-access", host_name="cloud"} | json | host = "cloud.eloque.nz" [5m]))'' "{{status}}") ];
        ds = loki;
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
}
