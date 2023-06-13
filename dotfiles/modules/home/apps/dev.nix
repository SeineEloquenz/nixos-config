{ config, lib, pkgs, ... }:

{

  imports = [
    ./vscode.nix
    ./ps_tm.nix
  ];

  config = lib.mkIf config.profiles.apps.dev {

    programs.kubernetes = {
      enable = true;
      enable-helm = true;
      clusters = [ "cojo.sh" ];
    };

    home.packages = with pkgs; [
      jetbrains.idea-ultimate
      maven
      java-mission-control
      android-studio
      nix-prefetch-git
      imagemagick
      watson
    ];
  };
}
