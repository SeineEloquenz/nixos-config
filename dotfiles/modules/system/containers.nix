{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.virtualisation.podman.enable {
    virtualisation.podman = {
      enableNvidia = builtins.elem "nvidia" config.services.xserver.videoDrivers;
      dockerCompat = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };

    environment.systemPackages = [
      pkgs.podman-compose
    ];

    users.users.alexa.extraGroups = [ "podman" ];
  };
}
