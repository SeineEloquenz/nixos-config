{ config, pkgs, lib, ... }:
{
  config = with lib; mkIf (elem "steam" config.profiles.gaming) {
    programs.steam.enable = true;
    hardware.steam-hardware.enable = true;

    environment.sessionVariables = {
      GDK_SCALE = "1";
    };

    programs.steam.extraCompatPackages = with pkgs; [ proton-ge-bin ];

    environment.systemPackages = with pkgs; [
      steam-run-native
      protontricks
    ];
  };
}
