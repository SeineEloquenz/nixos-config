# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{

  virtualisation.docker.enable = true;

  hardware.sensor.iio.enable = true;
  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "schedutil";
    };
  };

  networking.networkmanager.specific-networks = [
    "MCG-VPN"
  ];

  system.graphics.vendor = "amd";

  boot.resumeDevice = "/dev/disk/by-partlabel/Swap";

  boot.initrd.luks.devices."luks-7f9ffdbc-214f-4120-9cfa-50188ec486de".bypassWorkqueues = true;

  # Enable swap on luks
  boot.initrd.luks.devices."luks-9bcd72a0-0d4e-428a-9af7-bccce0738b7f".device = "/dev/disk/by-uuid/9bcd72a0-0d4e-428a-9af7-bccce0738b7f";
  boot.initrd.luks.devices."luks-9bcd72a0-0d4e-428a-9af7-bccce0738b7f".keyFile = "/crypto_keyfile.bin";

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.05"; # Did you read the comment?
}
