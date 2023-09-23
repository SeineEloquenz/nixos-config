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

  programs.vscode.zoom = 2;

  home.stateVersion = "23.05";
}
