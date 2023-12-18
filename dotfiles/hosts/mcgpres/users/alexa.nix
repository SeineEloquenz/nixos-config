{ config
, pkgs
, ...}:
{

  profiles.apps = [ "dev" "office" "texlive" ];

  services.nextcloud-client.symlink = "/run/media/alexa/IData/Nextcloud";

  programs.prismlauncher.enable = true;

  home.stateVersion = "22.11";
}
