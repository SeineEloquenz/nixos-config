{ lib
, pkgs
, ... }:
let
  version = "2.136.0";

  dockerPkg = pkgs.docker;
  docker = "${dockerPkg}/bin/docker";
in
{
  networking.firewall.allowedTCPPorts = [ 3333 ];

  virtualisation.docker = {
    enable = true;
    package = dockerPkg;

    autoPrune = {
      enable = true;
      dates = "daily";
      flags = [ "--all" ];
    };
  };

  environment.etc."ghostfolio/compose.yml".source = ./docker-compose.yml;

  environment.etc."ghostfolio/public.env".text = ''
    DATA_DIR=/var/lib/ghostfolio
    VERSION=${version}

    COMPOSE_PROJECT_NAME=ghostfolio

    # CACHE
    REDIS_HOST=redis
    REDIS_PORT=6379

    # POSTGRES
    POSTGRES_DB=ghostfolio-db
    POSTGRES_USER=user

    # VARIOUS
    DATABASE_URL=postgresql://''${POSTGRES_USER}:''${POSTGRES_PASSWORD}@postgres:5432/''${POSTGRES_DB}?connect_timeout=300&sslmode=prefer
  '';

  deployment.keys.ghostfolio-env = {
    name = "secrets.env";
    destDir = "/etc/ghostfolio";
    keyCommand = lib.fleet.mkKey "ghostfolio-env";
  };

  systemd.services.ghostfolio-compose = {
    description = "Ghostfolio ${version} docker compose service";
    after = [ "network.target" ];
 
    serviceConfig = {
      Type = "simple";
      ExecStart = "${docker} compose --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml up";
      ExecStop = "${docker} compose --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml down";
    };

    wantedBy = [ "multi-user.target" ];
  };
}
