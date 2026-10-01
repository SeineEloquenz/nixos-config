{}:

{ config
, lib
, pkgs
, ... }:
let
  version = "v3.2.4";

  dockerPkg = pkgs.docker;
  docker = "${dockerPkg}/bin/docker";
in
{
  services.fleetTelemetry.scrape = {
    immich-api = "127.0.0.1:8081";
    immich-jobs = "127.0.0.1:8082";
  };

  virtualisation.docker = {
    enable = true;
    package = dockerPkg;

  };

  environment.etc."immich/compose.yml".source = ./docker-compose.yml;

  environment.etc."immich/public.env".text = ''
    # You can find documentation for all the supported env variables at https://immich.app/docs/install/environment-variables

    # The location where your uploaded files are stored
    UPLOAD_LOCATION=/var/lib/immich

    # The Immich version to use. You can pin this to a specific version like "v1.71.0"
    IMMICH_VERSION=${builtins.substring 0 2 version}
    NO_COLOR=1

    IMMICH_TELEMETRY_INCLUDE=all
    IMMICH_API_METRICS_PORT=8081
    IMMICH_MICROSERVICES_METRICS_PORT=8082

    # The values below this line do not need to be changed
    ###################################################################################
    DB_HOSTNAME=immich_postgres
    DB_USERNAME=postgres
    DB_DATABASE_NAME=immich

    REDIS_HOSTNAME=immich_redis
  '';

  sops.secrets.immich-env = {
    sopsFile = lib.mine.secretFile "cloud/immich-env";
    format = "binary";
    path = "/etc/immich/secrets.env";
  };

  systemd.services.immich-compose = {
    restartTriggers = [
      config.environment.etc."immich/compose.yml".source
      config.environment.etc."immich/public.env".source
    ];

    description = "Immich ${version} docker compose service";
    after = [ "network.target" "docker.service" ];
    requires = [ "docker.service" ];
 
    serviceConfig = {
      # compose relays container output; docker's log driver already shipped it
      StandardOutput = "null";
      Type = "simple";
      ExecStartPre = "${pkgs.bash}/bin/bash -c \"echo ${version}\"";
      ExecStart = "${docker} compose --ansi never --env-file /etc/immich/public.env --env-file /etc/immich/secrets.env -f /etc/immich/compose.yml up";
      ExecStop = "${docker} compose --ansi never --env-file /etc/immich/public.env --env-file /etc/immich/secrets.env -f /etc/immich/compose.yml down";
    };

    wantedBy = [ "multi-user.target" ];
  };
}
