{ config, lib, ... }:

let
  inherit (lib.mine) sso;

  fqdn = "obs.eloque.nz";
  port = 3000;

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
    grafana-secret-key = mkGrafanaSecret "grafana-secret-key";
    oidc-grafana = sso.secret "grafana" // { owner = "grafana"; };
  };

  networking.nftables.enable = true;

  services.grafana = {
    enable = true;

    settings = {
      database.wal = true;

      server = {
        protocol = "http";
        http_addr = "127.0.0.1";
        http_port = port;
        domain = fqdn;
        root_url = "https://${fqdn}/";
      };

      security = {
        disable_initial_admin_creation = true;
        secret_key = "$__file{${secretDir}/grafana-secret-key}";
        cookie_secure = true;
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
      auth = {
        login_maximum_inactive_lifetime_duration = "30d";
        disable_login_form = sso.only;
      };

      "auth.generic_oauth" = {
        enabled = true;
        name = "OpenID";
        client_id = "grafana";
        client_secret = "$__file{${config.sops.secrets.oidc-grafana.path}}";
        scopes = "openid email profile";
        auth_url = "${sso.url}/ui/oauth2";
        token_url = "${sso.url}/oauth2/token";
        api_url = "${sso.issuer "grafana"}/userinfo";
        use_pkce = true;
        allow_sign_up = true;
        auto_login = sso.only;
        login_attribute_path = "preferred_username";
        email_attribute_path = "email";
        name_attribute_path = "name";
        role_attribute_path = "contains(grafana_role[*], 'GrafanaAdmin') && 'GrafanaAdmin' || 'Viewer'";
        allow_assign_grafana_admin = true;
      };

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
