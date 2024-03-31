{ config, pkgs, lib, ... }:

{
  environment.systemPackages = with pkgs; [
    wineWowPackages.stagingFull
    winetricks
    mono
  ];
}
