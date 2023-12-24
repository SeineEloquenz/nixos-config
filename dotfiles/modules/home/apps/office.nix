{ config, lib, pkgs, ... }:
{
  config = with lib; mkIf (elem "office" config.profiles.apps) {
    home.packages = with pkgs; [
      gimp
      inkscape
      imagemagick
      libreoffice-fresh
      pdfarranger
      rnote
    ];
  };
}
