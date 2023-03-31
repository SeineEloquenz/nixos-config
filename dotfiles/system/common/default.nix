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

  users.users.alexa = {
    isNormalUser = true;
    description = "Alexander Linder";
    extraGroups = [ "networkmanager" "wheel" ];
    openssh.authorizedKeys.keys = [
      "ecdsa-sha2-nistp521 AAAAE2VjZHNhLXNoYTItbmlzdHA1MjEAAAAIbmlzdHA1MjEAAACFBAG2dlvxsK8sFLZaqupo3mqEU2llLMkep87cwW9Zu77lBRdPI7X/UOWV5rFToOD/gprWeNNM2Y/a4GCI1jc1X3QYhgHwkf+3odCYYy+0YT/pxjwl3XTKb05bJlOaK07j3j/XZoDMEgfgb+Ma7gQJOqL9qBA9mg6kYNOXSTkz4Wq2KgOjcQ== alexa@mcg-pres"
    ];
  };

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
    ncdu
    tldr
  ];
}
