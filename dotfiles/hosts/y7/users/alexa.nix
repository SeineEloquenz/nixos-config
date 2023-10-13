{ config
, pkgs
, ...}:
{

  profiles.apps = {
    art = true;
    dev = true;
    office = true;
    texlive = true;
  };

  programs.prismlauncher.enable = true;

  home.stateVersion = "23.05";
}
