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

  # ttyS0 exists but nothing is attached, so agetty exits and systemd restarts it forever
  systemd.services."serial-getty@ttyS0".enable = false;

  networking.useDHCP = false;
  networking.defaultGateway = { address = lib.mine.hostGateway config.networking.hostName; interface = "ens18"; };
  networking.nameservers = [ "1.1.1.1" ];
  networking.interfaces.ens18.ipv4 = {
    addresses = [ { address = lib.mine.hostIp config.networking.hostName; prefixLength = 32; } ];
  };
}
