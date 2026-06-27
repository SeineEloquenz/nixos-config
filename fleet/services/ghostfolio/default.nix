{ lib
, pkgs
, ... }:
let
  version = "3.17.0";
  dataDir = "/var/lib/ghostfolio";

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
    DATA_DIR=${dataDir}
    VERSION=${version}

    COMPOSE_PROJECT_NAME=ghostfolio

    # CACHE
    REDIS_HOST=redis
    REDIS_PORT=6379

    # POSTGRES
    POSTGRES_DB=ghostfolio-db
    POSTGRES_USER=user

    # VARIOUS
    DATABASE_URL=postgresql://''${POSTGRES_USER}:''${POSTGRES_PASSWORD}@postgres:5432/''${POSTGRES_DB}?connect_timeout=300

    # TRACKINSIGHT
    TRACKINSIGHT_BASE_URL=http://trackinsight-proxy:8191
    REQUEST_TIMEOUT=30000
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
      ExecStartPre = "${pkgs.bash}/bin/bash -c \"echo ${version}\"";
      ExecStart = "${docker} compose --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml up";
      ExecStop = "${docker} compose --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml down";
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
  '';

  deployment.keys.ghostfolio-feeder-env = {
    name = "feeder-secrets.env";
    destDir = "/etc/ghostfolio";
    keyCommand = lib.fleet.mkKey "ghostfolio-feeder-env";
  };
}
