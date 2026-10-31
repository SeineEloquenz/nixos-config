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
    (ouch.override { enableUnfree = true; })
    nix-tree
    dig
    tcpdump
    iputils
    traceroute
    ncdu
    tealdeer
    bat
    ripgrep
    fd
    eza
  ];
}
