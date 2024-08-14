{ config
, pkgs
, ...}:
{

  services.nextcloud-client.symlink = "/run/media/alexa/IData/Nextcloud";

  programs.prismlauncher.enable = true;
}
