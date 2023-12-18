{ config
, pkgs
, ...}:
{

  profiles.apps = [ "dev" "office" "texlive" ];

  programs.prismlauncher.enable = true;

  home.stateVersion = "23.05";
}
