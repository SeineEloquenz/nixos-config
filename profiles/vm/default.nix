{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./proxmox.nix
    (import ../guest-network.nix "ens18")
  ];

  # Bootloader.
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda";
  boot.loader.grub.useOSProber = true;

  services.qemuGuest.enable = true;

  # ttyS0 exists but nothing is attached, so agetty exits and systemd restarts it forever
  systemd.services."serial-getty@ttyS0".enable = false;
}
