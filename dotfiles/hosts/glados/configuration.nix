{ config, pkgs, ... }:

{
  imports = [
    ./drives.nix
    ./../../conditionals/gaming
  ];

  system.graphics.vendor = "amd";

  # Change uvcvideo quirks to account for buggy webcam driver
  boot.extraModprobeConfig = ''
    options uvcvideo quirks=1
  '';
}
