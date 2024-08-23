# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  system.graphics.vendor = "amd";

  boot.resumeDevice = "/dev/disk/by-partlabel/luks-swap";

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
