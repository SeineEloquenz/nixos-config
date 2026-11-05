{}:

{ lib
, ... }:
let
  version = "v3.3.6";
in
{
  imports = [
    (lib.mine.dockerCompose {
      name = "immich";
      inherit version;
      composeFile = ./docker-compose.yml;
      secretEnvFiles = [ "/etc/immich/secrets.env" ];
      env = ''
        # You can find documentation for all the supported env variables at https://immich.app/docs/install/environment-variables

        # The location where your uploaded files are stored
        UPLOAD_LOCATION=/var/lib/immich

        # The Immich version to use. You can pin this to a specific version like "v1.71.0"
        IMMICH_VERSION=${version}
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
    })
  ];

  services.fleetTelemetry.scrape = {
    immich-api = "127.0.0.1:8081";
    immich-jobs = "127.0.0.1:8082";
  };

  sops.secrets.immich-env = {
    sopsFile = lib.mine.secretFile "cloud/immich-env";
    format = "binary";
    path = "/etc/immich/secrets.env";
  };
}
