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

  services.nextcloud-client.symlink = "/run/media/alexa/Data/Nextcloud";

  programs.prismlauncher.enable = true;

  home.stateVersion = "22.11";
}
