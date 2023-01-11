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

  programs.texlive = {
    enable = true;
    inherit user;
    extraTexPackages = with pkgs; [
      juso-motion-template
    ];
  };

  environment.systemPackages = with pkgs; [
    jetbrains.idea-ultimate
    azul-mission-control
    dbeaver
    nix-prefetch-git
  ];
}
