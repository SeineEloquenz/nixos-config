{ config, pkgs, ... }:

{
  imports = [
    ./fonts.nix
    ./nix.nix
    ./sops.nix
    ./systemd.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "/boot/efi";

  # Setup keyfile
  boot.initrd.secrets = {
    "/crypto_keyfile.bin" = null;
  };

  environment.sessionVariables = {
    EDITOR = "nano";
  };

  services.openssh.enable = true;

  programs.ssh.startAgent = true;

  networking.firewall.enable = false;

  time.timeZone = "Europe/Berlin";

  i18n.defaultLocale = "en_US.utf8";

  console.keyMap = "de";

  programs.zsh = {
    enable = true;
    enableBashCompletion = true;
    autosuggestions.enable = true;
  };
  users.defaultUserShell = pkgs.zsh;
  environment.shells = with pkgs; [ zsh ];

  environment.systemPackages = with pkgs; [
    lm_sensors
    usbutils
    nano
    tree
    htop
    curl
    wget
    git
    git-lfs
    unrar
    zip
    unzip
    nix-tree
    dig
    tcpdump
    iputils
    traceroute
    ncdu
    tldr
  ];
}
