{ config, pkgs, lib, ... }:

let
  cfg = config.services.nextcloud-client;
in
{
  options.services.nextcloud-client = {
    symlink = lib.mkOption { type = lib.types.str; default = ""; };
  };
  config = {

    home.packages = [ pkgs.nextcloud-client ];

    gnome.autostart = [ pkgs.nextcloud-client ];

    home.file."Nextcloud" = lib.mkIf (cfg.symlink != "") {
      target = "Nextcloud";
      source = config.lib.file.mkOutOfStoreSymlink cfg.symlink;
    };
  };
}
