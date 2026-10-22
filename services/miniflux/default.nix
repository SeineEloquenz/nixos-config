{ config, lib, ... }:
let
  inherit (lib.mine) sso;
in
{
  services.fleetTelemetry.scrape.miniflux = "127.0.0.1:9999";

  sops.secrets.miniflux-env = {
    sopsFile = lib.mine.secretFile "heap/miniflux-env";
    format = "binary";
    path = "/etc/miniflux.env";
  };

  sops.secrets.oidc-miniflux = sso.secret "miniflux";

  services.miniflux = {
    enable = true;
    config = {
      LISTEN_ADDR = "127.0.0.1:9999";
      METRICS_COLLECTOR = "1";
      METRICS_ALLOWED_NETWORKS = "127.0.0.1/32";

      OAUTH2_PROVIDER = "oidc";
      OAUTH2_CLIENT_ID = "miniflux";
      OAUTH2_CLIENT_SECRET_FILE = "%d/oidc-secret";
      OAUTH2_REDIRECT_URL = "https://rss.eloque.nz/oauth2/oidc/callback";
      OAUTH2_OIDC_DISCOVERY_ENDPOINT = sso.issuer "miniflux";
      OAUTH2_OIDC_PROVIDER_NAME = "OpenID";
      OAUTH2_USER_CREATION = "1";
      DISABLE_LOCAL_AUTH = if sso.only then "1" else "0";
    };
    adminCredentialsFile = "/etc/miniflux.env";
  };

  systemd.services.miniflux.serviceConfig.LoadCredential =
    "oidc-secret:${config.sops.secrets.oidc-miniflux.path}";
}
