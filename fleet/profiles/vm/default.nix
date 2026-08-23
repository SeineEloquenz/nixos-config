{ config
, pkgs
, lib
, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./proxmox.nix
  ];

  # Bootloader.
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda";
  boot.loader.grub.useOSProber = true;

  services.qemuGuest.enable = true;

  networking.defaultGateway = { address = lib.fleet.hostGateway config.networking.hostName; interface = "ens18"; };
  networking.nameservers = [ "1.1.1.1" ];
  networking.interfaces.ens18.ipv4 = {
    addresses = [ { address = lib.fleet.hostIp config.networking.hostName; prefixLength = 32; } ];
  };
}
