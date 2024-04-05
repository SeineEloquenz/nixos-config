{ lib, ... }:
let
  port = 80;
in
{
  deployment.keys.freeepic = {
    name = "config.json";
    destDir = "/var/lib/freeepic";
    keyFile = lib.fleet.mkKeyFile "epic.json";
  };

  networking.firewall.allowedTCPPorts = [ port ];

  virtualisation.oci-containers.containers = {
    freeepic = {
      image = "charlocharlie/epicgames-freegames:latest";
      autoStart = true;
      environment = {
        RUN_ON_STARTUP = "true";
        CRON_SCHEDULE = "0 0/6 * * *";
        LOG_LEVEL = "info";
      };
      ports = [
        "${toString port}:3000"
      ];
      volumes = [
        "/var/lib/freeepic:/usr/app/config:rw"
      ];
    };
  };
}
