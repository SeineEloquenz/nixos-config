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

  # a host that stops pushing disappears from Prometheus entirely, so absence has to be
  # asserted per known host rather than derived from the data
  # 25m rides through the nightly ISP reconnect that cuts mail off for ~17 min
  hostDownRules = map (h: rule {
    uid = "fleet-host-down-${h}";
    title = "Host ${h} stopped reporting";
    summary = "${h} has sent no telemetry for 25 minutes.";
    datasourceUid = "prometheus";
    expr = ''absent(otelcol_process_uptime_total{host_name="${h}"})'';
    pending = "25m";
  }) reportingHosts;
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
          rules = hostDownRules ++ [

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
      ];
    };
  };
}
