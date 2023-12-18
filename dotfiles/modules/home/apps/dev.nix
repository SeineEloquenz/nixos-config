{ config, lib, pkgs, ... }:

{

  imports = [
    ./vscode.nix
  ];

  config = with lib; mkIf (elem "dev" config.profiles.apps) {

    home.packages = with pkgs; [
      nix-prefetch-git
      imagemagick
      watson
    ];
  };
}
