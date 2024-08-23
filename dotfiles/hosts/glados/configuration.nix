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

  fileSystems."/" = {
    device = "/dev/disk/by-label/root";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-root" = {
    device = "/dev/disk/by-partlabel/luks-root";
    bypassWorkqueues = true;
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/EFI";
    fsType = "vfat";
    options = [ "fmask=0022" "dmask=0022" ];
  };

  boot.initrd.luks.devices."luks-swap" = {
    device = "/dev/disk/by-partlabel/luks-swap";
    keyFile = "/crypto_keyfile.bin";
  };

  swapDevices = [ { device = "/dev/disk/by-label/swap"; } ];
}
