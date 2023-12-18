{ config, pkgs, lib, ... }:
{
  config = with lib; mkIf (elem "steam" config.profiles.gaming) {
    programs.steam.enable = true;
    hardware.steam-hardware.enable = true;

    environment.sessionVariables = {
      GDK_SCALE = "1";
    };

    environment.systemPackages = with pkgs; [
      steam-run-native
      protonup
      protontricks
    ];
  };
}
