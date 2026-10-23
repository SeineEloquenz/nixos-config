{ domain }:
{ config, lib, ... }:
let
  inherit (lib.mine) sso;
in
{
  sops.secrets.oidc-paperless = sso.secret "paperless";

  sops.templates."paperless-oidc.env".restartUnits = map (unit: "paperless-${unit}.service") [ "web" "scheduler" "task-queue" "consumer" ];
  sops.templates."paperless-oidc.env".content = ''
    PAPERLESS_SOCIALACCOUNT_PROVIDERS='${builtins.toJSON {
      openid_connect = {
        OAUTH_PKCE_ENABLED = true;
        APPS = [{
          provider_id = "kanidm";
          name = "OpenID";
          client_id = "paperless";
          secret = config.sops.placeholder.oidc-paperless;
          settings.server_url = sso.issuer "paperless";
        }];
      };
    }}'
  '';

  services.paperless = {
    enable = true;

    address = "127.0.0.1";
    port = 8000;

    environmentFile = config.sops.templates."paperless-oidc.env".path;

    settings = {
      # Run sudo -u paperless /var/lib/paperless-manage createsuperuser to initially create the account
      PAPERLESS_URL = "https://docs.${domain}";
      PAPERLESS_ADMIN_USER = "SeineEloquenz";

      PAPERLESS_OCR_LANGUAGE = "deu+eng";
      PAPERLESS_OCR_SKIP_ARCHIVE_FILE = "with_text";

      PAPERLESS_ENABLE_COMPRESSION = false; #nginx does compression which is more efficient

      PAPERLESS_APPS = "allauth.socialaccount.providers.openid_connect";
      PAPERLESS_SOCIAL_AUTO_SIGNUP = true;
      PAPERLESS_DISABLE_REGULAR_LOGIN = sso.only;
      PAPERLESS_REDIRECT_LOGIN_TO_SSO = sso.only;
    };
  };
}
