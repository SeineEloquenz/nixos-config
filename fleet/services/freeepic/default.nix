{ lib
, pkgs
, ... }:
let
  port = 80;

  update-containers = pkgs.writeShellScriptBin "update-containers" ''
    SUDO=""
    if [[ $(id -u) -ne 0 ]]; then
      SUDO="sudo"
    fi

    images=$($SUDO ${pkgs.podman}/bin/podman ps -a --format="{{.Image}}" | sort -u)

    for image in $images
    do
      $SUDO ${pkgs.podman}/bin/podman pull $image
    done
  '';
in
{
  sops.secrets.freeepic = {
    sopsFile = lib.fleet.secretFile "epic.json";
    format = "binary";
    path = "/var/lib/freeepic/config.json";
  };

  networking.firewall.allowedTCPPorts = [ port ];

  virtualisation.oci-containers.containers = {
    freeepic = {
      image = "charlocharlie/epicgames-freegames:latest";
      autoStart = true;
      environment = {
        RUN_ON_STARTUP = "true";
        CRON_SCHEDULE = "0 */6 * * *";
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

  systemd.timers = {
    update-containers = {
      timerConfig = {
        Unit = "update-containers.service";
        OnCalendar = "monthly";
      };
      wantedBy = [ "timers.target" ];
    };
  };

  systemd.services = {
    update-containers = {
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "update-containers";
      };
    };
  };
}
