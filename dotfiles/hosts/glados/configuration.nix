{ config, pkgs, ... }:

{
  imports = [
    ./../../conditionals/gaming
    ./../../conditionals/sunshine
  ];

  system.graphics.vendor = "amd";

  # Change uvcvideo quirks to account for buggy webcam driver
  boot.extraModprobeConfig = ''
    options uvcvideo quirks=1
  '';

  # Additional drives

  # SData
  fileSystems."/run/media/alexa/SData" = {
    device = "/dev/disk/by-label/SData";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-SData" = {
    device = "/dev/disk/by-partlabel/luks-SData";
    bypassWorkqueues = true;
  };

  # IData
  fileSystems."/run/media/alexa/IData" = {
    device = "/dev/disk/by-label/IData";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-IData" = {
    device = "/dev/disk/by-partlabel/luks-IData";
    bypassWorkqueues = true;
  };
}
