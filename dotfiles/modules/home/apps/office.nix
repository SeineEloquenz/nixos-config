{ config, lib, pkgs, ... }:
{
  config = lib.mkIf config.profiles.apps.office {
    home.packages = with pkgs; [
      gimp
      inkscape
      imagemagick
      libreoffice
      pdfarranger
      rnote
    ];
  };
}
