{ lib
, pkgsUnstable
, ... }:

let
  domain = "eloque.nz";
  port = 8080;
in
{
  networking.firewall.allowedTCPPorts = [ port ];

  services.tandoor-recipes = {
    inherit port;
    enable = true;
    package = pkgsUnstable.tandoor-recipes;

    address = "0.0.0.0";

    # https://docs.tandoor.dev/system/configuration/
    extraConfig = {
      MEDIA_ROOT = "/var/lib/tandoor-recipes/media";

      SORT_TREE_BY_NAME = 1;
      DISABLE_EXTERNAL_CONNTECTORS = 1;
      GUNICORN_MEDIA = 1;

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

  systemd.services.tandoor-recipes.serviceConfig = {
    EnvironmentFile = "/etc/tandoor-secrets.env";
  };

}
