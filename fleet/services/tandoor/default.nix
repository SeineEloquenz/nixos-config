{ lib
, pkgsUnstable
, ... }:

let
  domain = "eloque.nz";
  port = 8080;
in
{
  networking.firewall.allowedTCPPorts = [ port 80 ];

  services.tandoor-recipes = {
    inherit port;
    enable = true;

    # Until nixos 25.11
    package = pkgsUnstable.tandoor-recipes;

    address = "0.0.0.0";

    # https://docs.tandoor.dev/system/configuration/
    extraConfig = {
      MEDIA_ROOT = "/var/lib/tandoor-recipes/media";

      SORT_TREE_BY_NAME = 1;
      DISABLE_EXTERNAL_CONNECTORS = 1;
      GUNICORN_MEDIA = 0;

      EMAIL_HOST = "mail.${domain}";
      EMAIL_PORT = 587;
      EMAIL_HOST_USER = "no-reply@${domain}";
      EMAIL_USE_TLS = 1;
      DEFAULT_FROM_EMAIL = "no-reply@${domain}";     
    };
  };

  deployment.keys.tandoor-secrets = {
    name = "tandoor-secrets.env";
    destDir = "/etc";
    user = "nginx";
    keyCommand = lib.fleet.mkKey "tandoor-secrets.env";
  };

  users.groups.tandoor_recipes = {};
  users.users.tandoor_recipes = {
    group = "tandoor_recipes";
    isSystemUser = true;
  };

  systemd.services.tandoor-recipes.serviceConfig = {
    WorkingDirectory = lib.mkForce "/var/lib/tandoor-recipes";
    EnvironmentFile = "/etc/tandoor-secrets.env";
    DynamicUser = lib.mkForce false;
  };

  services.nginx = {
    enable = true;
    user = "tandoor_recipes";

    recommendedGzipSettings = true;
    recommendedOptimisation = true;

    virtualHosts.tandoor-media = {
      default = true;
      locations."/".alias = "/var/lib/tandoor-recipes/";
    };
  };
}
