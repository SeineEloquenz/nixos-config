{ config, pkgs, ... }:

{
  imports = [
      ./drives.nix
      ./audio.nix
      # Import base modules
      ../../system/amd.nix
      ../../system/docker.nix
      ../../system/gnome
      ../../system/gaming
      ../../system/idrac.nix
      ../../system/apps/office.nix
      ../../system/apps/dev.nix
      ../../system/apps/art.nix
    ];

  powerManagement.cpuFreqGovernor = "schedutil";

  networking.networkmanager = {
    specific-networks = [
      "MCG-VPN"
    ];
  };

  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
  };

  boot.extraModprobeConfig = ''
    options amd_gpu audio=0
  '';

  hardware.opengl.enable = true;
  hardware.opengl.driSupport32Bit = true;

  boot.initrd.luks.devices."luks-34b0b579-752b-42b4-80f6-785b31e71e62".bypassWorkqueues = true;

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "/boot/efi";

  # Setup keyfile
  boot.initrd.secrets = {
    "/crypto_keyfile.bin" = null;
  };

  # Enable swap on luks
  boot.initrd.luks.devices."luks-4e29a1ac-b2fe-44fd-956d-183e308be97e".device = "/dev/disk/by-uuid/4e29a1ac-b2fe-44fd-956d-183e308be97e";
  boot.initrd.luks.devices."luks-4e29a1ac-b2fe-44fd-956d-183e308be97e".keyFile = "/crypto_keyfile.bin";

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "22.11"; # Did you read the comment?
  home-manager.users.alexa = {
    home.stateVersion = "22.11";
  };
}
