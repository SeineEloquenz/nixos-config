{ config
, pkgs
, ...}:
{
  programs.prismlauncher.enable = true;

  home.stateVersion = "23.05";
}
