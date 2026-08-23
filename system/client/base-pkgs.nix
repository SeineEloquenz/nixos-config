{ pkgs, ... }:

{
  environment.defaultPackages = [];

  environment.systemPackages = with pkgs; [
    lm_sensors
    usbutils
    tree
    curl
    wget
    rsync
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
