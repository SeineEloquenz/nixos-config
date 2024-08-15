{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.virtualisation.docker.enable {
    virtualisation.docker = {
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };

    environment.systemPackages = [
      pkgs.docker-compose
    ];

  };
}
