{ config, pkgs, ... }:

{
  fileSystems."/" = {
    device = "/dev/mapper/luks-root";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-root" = {
    device = "/dev/disk/by-partlabel/luks-root";
    bypassWorkqueues = true;
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/EFI";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };
}
