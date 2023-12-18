{ config, pkgs, lib, ... }:
{
  config = with lib; mkIf (elem "wine" config.profiles.gaming) {

    environment.systemPackages = with pkgs; [
      wineWowPackages.stagingFull
      winetricks
      mono
    ];
  };
}
