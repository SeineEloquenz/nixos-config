{ config, lib, hostsInfo, ... }:

let
  secretDir = "/etc/grafana";

  recipient = "ops@eloque.nz";
  sender = "no-reply@eloque.nz";
  mailHost = "mail.eloque.nz:465";

  reportingHosts = lib.attrNames (
    lib.filterAttrs (_: v: (v.class or "foreign") == "server") hostsInfo.hosts
  );

  query =
    {
      datasourceUid,
      expr,
      window,
      queryType ? "",
    }:
    {
      refId = "A";
      inherit queryType datasourceUid;
      relativeTimeRange = {
        from = window;
        to = 0;
      };
      model = {
        refId = "A";
        inherit expr queryType;
        instant = true;
      };
    };

  threshold = op: value: {
    refId = "B";
    queryType = "";
    datasourceUid = "__expr__";
    model = {
      refId = "B";
      type = "threshold";
      expression = "A";
      conditions = [ { evaluator = { type = op; params = [ value ]; }; } ];
    };
  };

  rule =
    {
      uid,
      title,
      summary,
      datasourceUid,
      expr,
      pending,
      window ? 600,
      over ? 0,
      op ? "gt",
      queryType ? "",
    }:
    {
      inherit uid title;
      condition = "B";
      data = [
        (query { inherit datasourceUid expr window queryType; })
        (threshold op over)
      ];
      for = pending;
      noDataState = "OK";
      execErrState = "Error";
      annotations.summary = summary;
      labels = { };
      isPaused = false;
    };

  knownHosts = lib.concatMapStringsSep " or " (
    h: ''label_replace(vector(1), "host_name", "${h}", "", "")''
  ) reportingHosts;
in
{
  sops.secrets.grafana-smtp-password = {
    sopsFile = lib.mine.secretFile "obs/no-reply-pw";
    format = "binary";
    path = "${secretDir}/smtp-password";
    owner = "grafana";
    group = "grafana";
  };

  services.grafana.settings.smtp = {
    enabled = true;
    host = mailHost;
    user = sender;
    password = "$__file{${secretDir}/smtp-password}";
    from_address = sender;
    from_name = "Grafana";
    startTLS_policy = "NoStartTLS";
  };

  services.grafana.provision.alerting = {
    contactPoints.settings = {
      apiVersion = 1;
      contactPoints = [
        {
          orgId = 1;
          name = "ops";
          receivers = [
            {
              uid = "ops-email";
              type = "email";
              settings.addresses = recipient;
            }

          ];
        }
      ];
    };

    policies.settings = {
      apiVersion = 1;
      policies = [
        {
          orgId = 1;
          receiver = "ops";
          group_by = [ "alertname" "host_name" ];
          group_wait = "30s";
          group_interval = "5m";
          repeat_interval = "12h";
        }
      ];
    };

    rules.settings = {
      apiVersion = 1;
      groups = [
        {
          orgId = 1;
          name = "fleet";
          folder = "Fleet";
          interval = "1m";
          rules = [

            # a host that stops pushing disappears from Prometheus entirely, so absence is
            # asserted against the known host list rather than derived from the data
            # 25m rides through the nightly ISP reconnect that cuts mail off for ~17 min
            (rule {
              uid = "fleet-host-down";
              title = "Host stopped reporting";
              summary = "{{ $labels.host_name }} has sent no telemetry for 25 minutes.";
              datasourceUid = "prometheus";
              expr = "(${knownHosts}) unless on (host_name) group by (host_name) (otelcol_process_uptime_total)";
              pending = "25m";
            })

            (rule {
              uid = "fleet-unit-failed";
              title = "systemd unit failed";
              summary = "{{ $labels.name }} is failed on {{ $labels.host_name }}.";
              datasourceUid = "prometheus";
              expr = ''max by (host_name, name) (node_systemd_unit_state{state="failed"})'';
              pending = "5m";
            })

            # a host that cannot export at all never delivers this counter either, so total
            # failure surfaces as fleet-host-down. What lands here is downstream rejection,
            # most often obs hitting Loki's ingestion limit.
            (rule {
              uid = "fleet-export-failing";
              title = "Telemetry export failing";
              summary = "{{ $labels.host_name }} is failing to deliver telemetry downstream.";
              datasourceUid = "prometheus";
              expr = ''sum by (host_name) (rate(otelcol_exporter_send_failed_log_records_total[10m]))'';
              pending = "25m";
            })

            (rule {
              uid = "fleet-metrics-dropped";
              title = "Metrics export failing";
              summary = "{{ $labels.host_name }} is failing to deliver metrics downstream.";
              datasourceUid = "prometheus";
              expr = ''sum by (host_name) (rate(otelcol_exporter_send_failed_metric_points_total[10m]))'';
              pending = "25m";
            })

            (rule {
              uid = "fleet-filesystem-full";
              title = "Filesystem above 85%";
              summary = "{{ $labels.mountpoint }} on {{ $labels.host_name }} is {{ humanize $values.A.Value }}% full.";
              datasourceUid = "prometheus";
              expr = ''100 * sum by (host_name, mountpoint) (system_filesystem_usage_bytes{state="used", type=~"ext4|vfat"}) / sum by (host_name, mountpoint) (system_filesystem_usage_bytes{type=~"ext4|vfat"})'';
              over = 85;
              pending = "15m";
            })

            (rule {
              uid = "fleet-memory-pressure";
              title = "Host stalling on memory";
              summary = "{{ $labels.host_name }} is fully stalled on memory {{ humanizePercentage $values.A.Value }} of the time.";
              datasourceUid = "prometheus";
              # memory *level* does not catch this: obs sat at 70% used while stalling 24% of
              # the time, wedging Loki for two hours. PSI is the signal that moved.
              expr = ''rate(node_pressure_memory_stalled_seconds_total[5m])'';
              over = 0.1;
              pending = "10m";
            })

            (rule {
              uid = "fleet-cert-expiring";
              title = "TLS certificate expiring";
              summary = "{{ $labels.cn }} on {{ $labels.host_name }} expires in {{ humanize $values.A.Value }} days ({{ $labels.path }}).";
              datasourceUid = "prometheus";
              expr = ''(min by (host_name, cn, path) (ssl_cert_not_after_seconds) - time()) / 86400'';
              op = "lt";
              over = 21;
              pending = "1h";
            })

          ];
        }
        {
          orgId = 1;
          name = "quits";
          folder = "Services";
          interval = "1m";
          rules = [

            (rule {
              uid = "quits-down";
              title = "Quits relay stopped reporting";
              summary = "quits-server on heap has exported no metrics for 10 minutes.";
              datasourceUid = "prometheus";
              expr = ''absent(quits_build_info{host_name="heap"})'';
              pending = "10m";
            })

            (rule {
              uid = "quits-5xx";
              title = "Quits relay returning server errors";
              summary = "{{ humanizePercentage $values.A.Value }} of requests to quits-server are failing.";
              datasourceUid = "prometheus";
              expr = ''sum by (host_name) (rate(quits_http_requests_total{status=~"5..", status!="507"}[10m])) / sum by (host_name) (rate(quits_http_requests_total[10m]))'';
              over = 0.05;
              pending = "10m";
            })

            (rule {
              uid = "quits-push-latency";
              title = "Quits pushes are slow";
              summary = "p95 push latency on {{ $labels.host_name }} is {{ humanizeDuration $values.A.Value }}.";
              datasourceUid = "prometheus";
              expr = ''histogram_quantile(0.95, sum by (host_name, le) (rate(quits_http_request_duration_seconds_bucket{route="/v1/groups/{id}/changes", method="POST"}[10m])))'';
              over = 1;
              pending = "15m";
            })

            (rule {
              uid = "quits-ratelimited";
              title = "Quits relay is rate limiting";
              summary = "quits-server on {{ $labels.host_name }} is rejecting {{ humanize $values.A.Value }} requests/s as rate limited.";
              datasourceUid = "prometheus";
              expr = ''sum by (host_name) (rate(quits_http_requests_total{status="429"}[15m]))'';
              over = 1;
              pending = "30m";
            })


            # These now fail the push with 413/507 rather than being silently swallowed by a 200,
            # so the client reports them and stops retrying. The alert therefore means users are
            # blocked, not that data was lost. "stale" is excluded on purpose: that is an ordinary
            # last-write-wins loser, not a refusal.
            (rule {
              uid = "quits-records-dropped";
              title = "Quits clients are blocked by relay limits";
              summary = "quits-server on {{ $labels.host_name }} is refusing records that clients cannot store, so their groups have stopped syncing.";
              datasourceUid = "prometheus";
              expr = ''sum by (host_name) (rate(quits_records_rejected_total{reason=~"group_full|oversize"}[1h]))'';
              pending = "30m";
            })

            (rule {
              uid = "quits-creates-refused";
              title = "Quits is refusing new groups";
              summary = "quits-server on {{ $labels.host_name }} is at its group cap and turning users away.";
              datasourceUid = "prometheus";
              expr = ''sum by (host_name) (rate(quits_group_creates_total{outcome="capacity"}[15m]))'';
              pending = "15m";
            })


            # `quits_max_groups` is 0 when the cap is disabled, and a bare ratio against it is
            # +Inf, which clears any threshold. The `and on` guard drops those instances instead
            # of alerting forever on a relay that has no cap at all.
            (rule {
              uid = "quits-group-cap";
              title = "Quits is near its group cap";
              summary = "quits-server on {{ $labels.host_name }} is {{ humanize $values.A.Value }}% of the way to its group cap.";
              datasourceUid = "prometheus";
              expr = ''100 * max by (host_name) (quits_groups) / max by (host_name) (quits_max_groups) and on (host_name) (max by (host_name) (quits_max_groups) > 0)'';
              over = 80;
              pending = "15m";
            })

            # Absent when reaping is disabled entirely, which noDataState = OK swallows. What this
            # catches is the reaper task dying while the relay keeps serving, where storage grows
            # with nothing else to notice.
            (rule {
              uid = "quits-reaper-stalled";
              title = "Quits reaper has stalled";
              summary = "The reaper on {{ $labels.host_name }} last completed {{ humanizeDuration $values.A.Value }} ago.";
              datasourceUid = "prometheus";
              expr = ''time() - max by (host_name) (quits_reaper_last_success_timestamp_seconds)'';
              over = 14400;
              pending = "30m";
            })
          ];
        }
      ];
    };
  };
}
