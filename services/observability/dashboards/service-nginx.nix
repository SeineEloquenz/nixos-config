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
  services.fleetDashboards."service-nginx" = {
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

      # rproxy splices these connections without ever parsing a request, so they appear nowhere in nginx_http_requests_total or the access log
      (timeseries {
        title = "SNI routing (rproxy stream)";
        targets = [ (lokiTarget "A" ''sum by (sni) (rate({service_name="nginx-stream"} | json [5m]))'' "{{sni}}") ];
        ds = loki;
        unit = "reqps";
        x = 0; y = 49;
      })
      (timeseries {
        title = "Failed SNI sessions";
        targets = [ (lokiTarget "A" ''sum by (sni, status) (rate({service_name="nginx-stream"} | json | status != "200" [5m]))'' "{{sni}} {{status}}") ];
        ds = loki;
        unit = "reqps";
        x = 12; y = 49;
      })

      (logs {
        title = "Failed requests";
        expr = ''{service_name="nginx-access"} | json | status >= 400 | line_format `{{printf "%-3s" .status}} {{printf "%-6s" .method}} {{.host}}{{.uri}}  ·  {{.remote_addr}}  ·  {{.request_time}}s  ·  {{.bytes}}B  ·  {{.host_name}}`'';
        y = 57;
      })
    ];
  };
}
