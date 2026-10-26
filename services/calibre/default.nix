{ config
, lib
, pkgs
, ... }:
let
  inherit (lib.mine) sso;
  cfg = config.services.calibre-web;
  appDb = "/var/lib/${cfg.dataDir}/app.db";
in
{
  sops.secrets.oidc-calibre = sso.secret "calibre";

  services.calibre-web = {
    enable = true;

    calibrePackage = pkgs.calibre-no-speech;

    package = pkgs.calibre-web.overridePythonAttrs (old: rec {
      # adds a generic OpenID Connect provider that creates accounts on first login and can
      # turn off the password form (OPDS basic auth is untouched)
      patches = (old.patches or []) ++ [ ./oidc.patch ];
      dependencies = old.dependencies ++ old.optional-dependencies.kobo ++ old.optional-dependencies.oauth;
    });

    listen.ip = "127.0.0.1";
    listen.port = 8083;

    options = {
      enableBookUploading = true;
      enableBookConversion = true;
      enableKepubify = false;
      calibreLibrary = "/var/lib/calibre";
    };
  };

  # The pre-start migration loads the whole app from a cold cache after each deploy.
  systemd.services.calibre-web.serviceConfig.TimeoutStartSec = "5min";

  systemd.services.calibre-web = {
    environment = {
      CALIBRE_OIDC_DISCOVERY_URL = sso.issuer "calibre";
      CALIBRE_OIDC_CLIENT_ID = "calibre";
      CALIBRE_OIDC_CLIENT_SECRET_FILE = "%d/oidc-secret";
      CALIBRE_OIDC_ONLY = if sso.only then "1" else "0";
    };
    serviceConfig.LoadCredential = "oidc-secret:${config.sops.secrets.oidc-calibre.path}";
    restartTriggers = [ config.sops.secrets.oidc-calibre.sopsFile ];

    # the OpenID provider is only offered with the OAuth login type, which lives in the database
    serviceConfig.ExecStartPre = lib.mkAfter [
      (pkgs.writeShellScript "calibre-web-login-type" ''
        ${pkgs.sqlite}/bin/sqlite3 ${appDb} "update settings set config_login_type = 2"
      '')
    ];
  };

  services.nginx.virtualHosts."books.eloque.nz".locations."/".extraConfig = ''
    proxy_busy_buffers_size 1024k;
    proxy_buffers 4 512k;
    proxy_buffer_size 1024k;
    # calibre-web takes the scheme for its OAuth redirect url from this header only
    proxy_set_header X-Scheme $scheme;
  '';
}
