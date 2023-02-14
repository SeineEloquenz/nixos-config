{ config, pkgs, ... }:

let

  user = "alexa";

in {

  imports = [
    ./vscode.nix
  ];

  programs.kubernetes = {
    enable = true;
    enable-helm = true;
    inherit user;

    clusters = [
      "gaymops"
    ];
  };

  environment.systemPackages = with pkgs; [
    jetbrains.idea-ultimate
    java-mission-control
    dbeaver
    nix-prefetch-git
  ];
}
