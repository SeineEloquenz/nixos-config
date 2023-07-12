{ ... }:
let
  user = "alexa";
in
{
  deployment.keys.freeepic = {
    name = "config.json";
    destDir = "/var/lib/freeepic";
    keyFile = "/home/${user}/.fleet/secrets/epic.json";
  };

  networking.firewall.allowedTCPPorts = [ 80 ];

  virtualisation.oci-containers.containers = {
    freeepic = {
      image = "charlocharlie/epicgames-freegames:latest";
      autoStart = true;
      environment = {
        RUN_ON_STARTUP = "true";
        CRON_SCHEDULE = "0 0/6 * * *";
        LOG_LEVEL = "info";
      };
      volumes = [
        "/var/lib/freeepic:/usr/app/config:rw"
      ];
      ports = [ "0.0.0.0:80:3000" ];
    };
  };
}
