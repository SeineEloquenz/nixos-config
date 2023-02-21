{ config, pkgs, ... }:

{

  imports = [
    ./vscode.nix
  ];

  programs.kubernetes = {
    enable = true;
    enable-helm = true;

    clusters = [
      "gaymops"
    ];
  };

  home.packages = with pkgs; [
    jetbrains.idea-ultimate
    java-mission-control
    beekeeper-studio
    nix-prefetch-git
    imagemagick
  ];
}
