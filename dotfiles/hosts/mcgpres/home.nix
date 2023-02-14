{ config
, pkgs
, ...}:
{
  imports = [
    ./audio.nix
    ../../home/texlive.nix
    ../../home/apps/office.nix
    ../../home/apps/dev.nix
    ../../home/apps/art.nix
    ../../home/idrac.nix
  ];

  programs.prismlauncher.enable = true;

  home.stateVersion = "22.11";
}
