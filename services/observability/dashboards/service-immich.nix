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
  services.fleetDashboards."service-immich" = {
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
}
