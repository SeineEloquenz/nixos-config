{ config, pkgs, lib, ... }:
{
  config = lib.mkIf config.profiles.gaming.wine {

    environment.systemPackages = with pkgs; [
      wineWowPackages.stagingFull
      winetricks
      mono
    ];
  };
}
