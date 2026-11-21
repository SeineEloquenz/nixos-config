{ domain }:

{ config, lib, ... }:
let
  client = "matrix";
  port = 8008;
  baseUrl = "https://matrix.${domain}";
in

{
  sops.secrets.oidc-matrix = lib.mine.sso.secret client;

  services.matrix-tuwunel = {
    enable = true;
    settings.global = {
      server_name = domain;
      address = [ "127.0.0.1" ];
      port = [ port ];

      allow_registration = false;
      login_with_password = !lib.mine.sso.only;
      new_user_displayname_suffix = "";

      trusted_servers = [ "matrix.org" ];

      identity_provider = [{
        brand = "kanidm";
        name = "OpenID";
        client_id = client;
        client_secret_file = "/run/credentials/tuwunel.service/oidc-secret";
        issuer_url = lib.mine.sso.issuer client;
        callback_url = "${baseUrl}/_matrix/client/unstable/login/sso/callback/${client}";
        registration = false;
        unique_id_fallbacks = false;
      }];
    };
  };

  systemd.services.tuwunel.serviceConfig.LoadCredential = [
    "oidc-secret:${config.sops.secrets.oidc-matrix.path}"
  ];
}
