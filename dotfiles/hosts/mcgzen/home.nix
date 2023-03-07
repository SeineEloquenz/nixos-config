{ config
, pkgs
, ...}:
{
  imports = [
    ../../home/texlive.nix
    ../../home/idrac.nix
  ];

  profiles.apps = {
    art = true;
    dev = true;
    office = true;
  };

  programs.prismlauncher.enable = true;

  home.stateVersion = "22.05";
}
