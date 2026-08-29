{ config, lib, hostsInfo, ... }:

let
  host = config.networking.hostName;
  fqdn = "${host}.${hostsInfo.internalDomain}";

  bind = lib.mine.hostIp host;
  port = 3000;

  vpnHub = lib.mine.hostIp "dns";

  secretDir = "/etc/grafana";

  lokiUrl = "http://127.0.0.1:3100";
  prometheusUrl = "http://127.0.0.1:9090";

  mkGrafanaSecret = name: {
    sopsFile = lib.mine.secretFile "obs/${name}";
    format = "binary";
    path = "${secretDir}/${name}";
    owner = "grafana";
    group = "grafana";
  };
in
{
  sops.secrets = {
    grafana-admin-password = mkGrafanaSecret "grafana-admin-password";
    grafana-secret-key = mkGrafanaSecret "grafana-secret-key";
  };

  networking.nftables.enable = true;

  networking.firewall.extraInputRules = ''
    ip saddr ${vpnHub} tcp dport ${toString port} accept
  '';

  services.grafana = {
    enable = true;

    settings = {
      server = {
        protocol = "http";
        http_addr = bind;
        http_port = port;
        domain = fqdn;
        root_url = "http://${fqdn}:${toString port}/";
      };

      security = {
        admin_user = "alexa";
        admin_password = "$__file{${secretDir}/grafana-admin-password}";
        secret_key = "$__file{${secretDir}/grafana-secret-key}";
        cookie_secure = false;
        cookie_samesite = "strict";
        content_security_policy = true;
        disable_gravatar = true;
      };

      users = {
        allow_sign_up = false;
        allow_org_create = false;
        auto_assign_org_role = "Viewer";
      };

      "auth.anonymous".enabled = false;
      "auth.basic".enabled = false;
      auth.login_maximum_inactive_lifetime_duration = "30d";

      analytics = {
        reporting_enabled = false;
        check_for_updates = false;
        feedback_links_enabled = false;
      };

      snapshots.external_enabled = false;
    };

    provision = {
      enable = true;

      datasources.settings = {
        apiVersion = 1;

        datasources = [
          {
            name = "Loki";
            type = "loki";
            uid = "loki";
            access = "proxy";
            url = lokiUrl;
            isDefault = true;
            editable = false;
          }
          {
            name = "Prometheus";
            type = "prometheus";
            uid = "prometheus";
            access = "proxy";
            url = prometheusUrl;
            jsonData.timeInterval = "60s";
            editable = false;
          }
        ];
      };
    };
  };
}
