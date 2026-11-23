{ config, lib, ... }:
let
  inherit (lib.mine) sso;

  domain = "forms.eloque.nz";
  port = 8484;
in
{
  sops.secrets.oidc-grist = sso.secret "grist";
  sops.secrets.grist-env = {
    sopsFile = lib.mine.secretFile "heap/grist-env";
    format = "binary";
  };
  sops.templates."grist-oidc.env".content = ''
    GRIST_OIDC_IDP_CLIENT_SECRET=${config.sops.placeholder.oidc-grist}
  '';

  services.grist = {
    enable = true;

    environment = {
      PORT = toString port;
      APP_HOME_URL = "https://${domain}";
      GRIST_ADMIN_EMAIL = "seine@eloque.nz";
      GRIST_IN_SERVICE = "true";

      GRIST_OIDC_SP_HOST = "https://${domain}";
      GRIST_OIDC_IDP_ISSUER = sso.issuer "grist";
      GRIST_OIDC_IDP_CLIENT_ID = "grist";
      # openid-client only accepts RS256 unless told otherwise, Kanidm signs with ES256.
      GRIST_OIDC_IDP_SKIP_END_SESSION_ENDPOINT = "true";
      GRIST_OIDC_IDP_EXTRA_CLIENT_METADATA = builtins.toJSON { id_token_signed_response_alg = "ES256"; };

      # GRIST_FORCE_LOGIN would also lock anonymous respondents out of published forms.
      GRIST_ANON_PLAYGROUND = "false";
      GRIST_ORG_CREATION_ANYONE = "false";
      # Defaults to GRIST_ORG_CREATION_ANYONE. Without personal orgs Grist fails to start.
      GRIST_PERSONAL_ORGS = "true";
      GRIST_TELEMETRY_LEVEL = "off";
      GRIST_ALLOW_AUTOMATIC_VERSION_CHECKING = "false";
    };

    environmentFiles = [
      config.sops.secrets.grist-env.path
      config.sops.templates."grist-oidc.env".path
    ];
  };

  systemd.services.grist-core.restartTriggers = [
    config.sops.secrets.grist-env.sopsFile
    config.sops.templates."grist-oidc.env".content
  ];
}
