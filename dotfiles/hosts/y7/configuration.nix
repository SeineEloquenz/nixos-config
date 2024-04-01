# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  system.graphics.vendor = "amd";

  boot.resumeDevice = "/dev/disk/by-partlabel/Swap";

  boot.initrd.luks.devices."luks-7f9ffdbc-214f-4120-9cfa-50188ec486de".bypassWorkqueues = true;

  # Enable swap on luks
  boot.initrd.luks.devices."luks-9bcd72a0-0d4e-428a-9af7-bccce0738b7f".device = "/dev/disk/by-uuid/9bcd72a0-0d4e-428a-9af7-bccce0738b7f";
  boot.initrd.luks.devices."luks-9bcd72a0-0d4e-428a-9af7-bccce0738b7f".keyFile = "/crypto_keyfile.bin";
}
