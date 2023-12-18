{ config, lib, pkgs, ... }:

{

  imports = [
    ./vscode.nix
  ];

  config = lib.mkIf config.profiles.apps.dev {

    home.packages = with pkgs; [
      nix-prefetch-git
      imagemagick
      watson
    ];
  };
}
