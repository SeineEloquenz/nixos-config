{ config
, pkgs
, ...}:
{
  imports = [
#    ../../home/texlive.nix
  ];

  programs.prismlauncher.enable = true;

  home.stateVersion = "22.05";
}
