{ config
, pkgs
, lib
, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  services.qemuGuest.enable = true;

  # Bootloader.
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/vda";
  boot.loader.grub.useOSProber = true;
}
