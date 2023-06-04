{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.virtualisation.docker.enable {
    virtualisation.docker = {
      enableNvidia = builtins.elem "nvidia" config.services.xserver.videoDrivers;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };

    environment.systemPackages = [
      pkgs.docker-compose
    ];

    users.users.alexa.extraGroups = [ "docker" ];
  };
}
