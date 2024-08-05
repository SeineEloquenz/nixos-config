{ lib
, ... }:

let
  port = 8080;
in
{
  networking.firewall.allowedTCPPorts = [ port ];

  services.tandoor-recipes = {
    inherit port;
    enable = true;

    address = "0.0.0.0";

    # https://docs.tandoor.dev/system/configuration/
    extraConfig = {
      SORT_TREE_BY_NAME = 1;
      DISABLE_EXTERNAL_CONNTECTORS = 1;
      GUNICORN_MEDIA = 1;
    };
  };

  deployment.keys.tandoor-secrets = {
    name = "tandoor-secrets.env";
    destDir = "/etc";
    user = "nginx";
    keyFile = lib.fleet.mkKeyFile "tandoor-secrets.env";
  };

  systemd.services.tandoor-recipes.serviceConfig = {
    EnvironmentFile = "/etc/tandoor-secrets.env";
  };

}
