{}:

{ lib
, pkgs
, ... }:
let
  dockerPkg = pkgs.docker;
  docker = "${dockerPkg}/bin/docker";
in
{
  networking.firewall.allowedTCPPorts = [ 2283 ];

  virtualisation.docker = {
    enable = true;
    package = dockerPkg;

    autoPrune = {
      enable = true;
      dates = "daily";
    };
  };

  environment.etc."immich/compose.yml".source = ./docker-compose.yml;
  deployment.keys.immich-env = {
    name = ".env";
    destDir = "/etc/immich";
    keyFile = lib.fleet.mkKeyFile "immich/env";
  };

  systemd.services.immich-compose = {
    description = "Immich docker compose service";
    after = [ "network.target" ];
 
    serviceConfig = {
      Type = "simple";
      ExecStart = "${docker} compose -f /etc/immich/compose.yml up";
      ExecStop = "${docker} compose -f /etc/immich/compose.yml down";
    };

    wantedBy = [ "multi-user.target" ];
  };
}
