{ ... }:

{
  imports = [ ./hardware-configuration.nix ];

  services.fleetTelemetry.collectionInterval = "300s";

  swapDevices = [
    { device = "/swapfile"; size = 2048; }
  ];

  # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
  boot.loader.grub.enable = false;
  # Enables the generation of /boot/extlinux/extlinux.conf
  boot.loader.generic-extlinux-compatible.enable = true;
}
