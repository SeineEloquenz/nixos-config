{ lib
, ... }:

let
  domain = "eloque.nz";
  port = 8080;

  user = "tandoor";
  group = user;
in
{
  networking.firewall.allowedTCPPorts = [ port 80 ];

  services.tandoor-recipes = {
    inherit user group port;
    enable = true;

    address = "0.0.0.0";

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
    };
  };

  sops.secrets.tandoor-secrets = {
    sopsFile = lib.fleet.secretFile "recipes/tandoor-secrets.env";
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
    EnvironmentFile = "/etc/tandoor-secrets.env";
    DynamicUser = lib.mkForce false;
  };

  services.nginx = {
    inherit user;
    enable = true;

    recommendedGzipSettings = true;
    recommendedOptimisation = true;

    virtualHosts.tandoor-media = {
      default = true;
      locations."/".alias = "/var/lib/tandoor-recipes/";
    };
  };
}
