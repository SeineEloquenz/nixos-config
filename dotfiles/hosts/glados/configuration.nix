{ config, pkgs, ... }:

{
  imports = [
    ./../../conditionals/ai
    ./../../conditionals/gaming
    ./../../conditionals/sunshine
  ];

  system.graphics.vendor = "amd";

  boot.kernelParams = [
    "video=DP-1:e"
    "mt7921e.disable_aspm=1"
  ];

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
