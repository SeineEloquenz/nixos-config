{ config, pkgs, inputs, ... }:

{
  imports = [
    ./fonts.nix
    ./nix.nix
    ./shell.nix
    ./sops.nix
    ./systemd.nix
  ];

  # Don't garbage collect flakes sources
  system.extraDependencies = let
    collectFlakeInputs = input: [ input ] ++ builtins.concatMap collectFlakeInputs (builtins.attrValues (input.inputs or {}));
  in
    builtins.concatMap collectFlakeInputs (builtins.attrValues inputs);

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
  programs.nano.enable = true;
  programs.nano.syntaxHighlight = true;

  services.openssh.enable = true;

  networking.firewall.enable = false;

  time.timeZone = "Europe/Berlin";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = { LC_TIME = "en_GB.UTF-8"; };

  console.keyMap = "de";

  programs.fish.enable = true;
  users.defaultUserShell = pkgs.fish;
  environment.shells = [ pkgs.fish ];

  programs.htop.enable = true;
  programs.htop.settings = {
    show_program_path = false;
  };

  environment.systemPackages = with pkgs; [
    lm_sensors
    usbutils
    tree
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
    bat
    ripgrep
    fd
    eza
  ];
}
