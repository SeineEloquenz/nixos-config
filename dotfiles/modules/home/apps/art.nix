{ config, lib, pkgs, ... }:

{
  config = lib.mkIf config.profiles.apps.art {
    home.packages = with pkgs; [
      gimp
      inkscape
      imagemagick
    ];
  };
}
