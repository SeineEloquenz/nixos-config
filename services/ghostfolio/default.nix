{ config
, lib
, pkgs
, ... }:
let
  version = "3.62.0";
  dataDir = "/var/lib/ghostfolio";

  dockerPkg = pkgs.docker;
  docker = "${dockerPkg}/bin/docker";
in
{
  networking.firewall.allowedTCPPorts = [ 3333 ];

  virtualisation.docker = {
    enable = true;
    package = dockerPkg;

  };

  environment.etc."ghostfolio/compose.yml".source = ./docker-compose.yml;

  environment.etc."ghostfolio/public.env".text = ''
    DATA_DIR=${dataDir}
    VERSION=${version}

    COMPOSE_PROJECT_NAME=ghostfolio

    NO_COLOR=1

    # CACHE
    REDIS_HOST=redis
    REDIS_PORT=6379

    # POSTGRES
    POSTGRES_DB=ghostfolio-db
    POSTGRES_USER=user

    # VARIOUS
    DATABASE_URL=postgresql://''${POSTGRES_USER}:''${POSTGRES_PASSWORD}@postgres:5432/''${POSTGRES_DB}?connect_timeout=300
  '';

  sops.secrets.ghostfolio-env = {
    sopsFile = lib.mine.secretFile "depot/ghostfolio-env";
    format = "binary";
    path = "/etc/ghostfolio/secrets.env";
  };

  systemd.services.ghostfolio-compose = {
    restartTriggers = [
      config.environment.etc."ghostfolio/compose.yml".source
      config.environment.etc."ghostfolio/public.env".source
      config.environment.etc."ghostfolio/profiles.json".source
      config.environment.etc."ghostfolio/feeder-public.env".source
    ];

    description = "Ghostfolio ${version} docker compose service";
    after = [ "network.target" ];
 
    serviceConfig = {
      # compose relays container output; docker's log driver already shipped it
      StandardOutput = "null";
      Type = "simple";
      ExecStartPre = "${pkgs.bash}/bin/bash -c \"echo ${version}\"";
      ExecStart = "${docker} compose --ansi never --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml up";
      ExecStop = "${docker} compose --ansi never --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml down";
    };

    wantedBy = [ "multi-user.target" ];
  };

  # Feeder
  environment.etc."ghostfolio/profiles.json".source = ./profiles.json;

  environment.etc."ghostfolio/feeder-public.env".text = ''
    DATA_DIR=${dataDir}

    HOST=http://ghostfolio:3333
    CRONTAB="00 * * * *"
    TZ="UTC"
    PYTHONWARNINGS="ignore"
    NO_COLOR=1
  '';

  sops.secrets.ghostfolio-feeder-env = {
    sopsFile = lib.mine.secretFile "depot/ghostfolio-feeder-env";
    format = "binary";
    path = "/etc/ghostfolio/feeder-secrets.env";
  };
}
