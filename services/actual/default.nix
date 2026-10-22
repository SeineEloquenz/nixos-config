{ config, lib, ... }:
let
  inherit (lib.mine) sso;
in
{
  services.actual = {
    enable = true;

    settings = {
      hostname = "127.0.0.1";
      port = 3000;
    };
  };

  sops.secrets.oidc-actual = sso.secret "actual";

  systemd.services.actual = {
    environment = {
      ACTUAL_OPENID_DISCOVERY_URL = sso.issuer "actual";
      ACTUAL_OPENID_CLIENT_ID = "actual";
      ACTUAL_OPENID_CLIENT_SECRET_FILE = "%d/oidc-secret";
      ACTUAL_OPENID_SERVER_HOSTNAME = "https://actual.eloque.nz";
      ACTUAL_LOGIN_METHOD = "openid";
    } // lib.optionalAttrs sso.only {
      ACTUAL_ALLOWED_LOGIN_METHODS = "openid";
      ACTUAL_OPENID_ENFORCE = "true";
    };

    serviceConfig.LoadCredential = "oidc-secret:${config.sops.secrets.oidc-actual.path}";
  };
}
