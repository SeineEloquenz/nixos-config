{ config, pkgs, lib, ... }:
{
  config = lib.mkIf config.profiles.gaming.steam {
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
