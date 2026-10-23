{ config
, lib
, ... }:

let
  inherit (lib.mine) sso;

  domain = "eloque.nz";
  port = 8080;

  user = "tandoor";
  group = user;
in
{
  services.tandoor-recipes = {
    inherit user group port;
    enable = true;

    address = "127.0.0.1";

    # https://docs.tandoor.dev/system/configuration/
    extraConfig = {
      ALLOWED_HOSTS = [ "recipes.${domain}" ];

      MEDIA_ROOT = "/var/lib/tandoor-recipes/media";

      SORT_TREE_BY_NAME = 1;
      DISABLE_EXTERNAL_CONNECTORS = 1;
      GUNICORN_MEDIA = 0;

      EMAIL_HOST = "mail.${domain}";
      EMAIL_PORT = 465;
      EMAIL_HOST_USER = "no-reply@${domain}";
      EMAIL_USE_TLS = 1;
      DEFAULT_FROM_EMAIL = "no-reply@${domain}";

      SOCIAL_PROVIDERS = "allauth.socialaccount.providers.openid_connect";
      SOCIAL_DEFAULT_ACCESS = 1;
      SOCIAL_DEFAULT_GROUP = "user";
    };
  };

  sops.secrets.oidc-tandoor = sso.secret "tandoor";

  sops.templates."tandoor-oidc.env".restartUnits = [ "tandoor-recipes.service" ];
  sops.templates."tandoor-oidc.env".content = ''
    SOCIALACCOUNT_PROVIDERS='${builtins.toJSON {
      openid_connect = {
        OAUTH_PKCE_ENABLED = true;
        APPS = [{
          provider_id = "kanidm";
          name = "OpenID";
          client_id = "tandoor";
          secret = config.sops.placeholder.oidc-tandoor;
          settings.server_url = sso.issuer "tandoor";
        }];
      };
    }}'
  '';

  sops.secrets.tandoor-secrets = {
    sopsFile = lib.mine.secretFile "recipes/tandoor-secrets.env";
    format = "binary";
    path = "/etc/tandoor-secrets.env";
    owner = user;
  };

  users.groups.${group} = {};
  users.users.${user} = {
    inherit group;
    isSystemUser = true;
  };

  systemd.services.tandoor-recipes.serviceConfig = {
    WorkingDirectory = lib.mkForce "/var/lib/tandoor-recipes";
    EnvironmentFile = [
      "/etc/tandoor-secrets.env"
      config.sops.templates."tandoor-oidc.env".path
    ];
    DynamicUser = lib.mkForce false;
  };

  services.nginx = {
    inherit user;
    enable = true;

    virtualHosts."recipes.${domain}".locations."/media/".alias = "/var/lib/tandoor-recipes/media/";
  };
}
