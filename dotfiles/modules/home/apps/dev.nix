{ config, lib, pkgs, ... }:

{

  imports = [
    ./vscode.nix
  ];

  config = lib.mkIf config.profiles.apps.dev {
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
      nix-prefetch-git
      imagemagick
    ];
  };
}
