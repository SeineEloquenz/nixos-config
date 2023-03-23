{ config, pkgs, lib, ... }:

let
  cfg = config.services.nextcloud-client;
in
{
  options.services.nextcloud-client = {
    symlink = lib.mkOption { type = lib.types.str; default = ""; };
  };

  config = lib.mkIf (cfg.symlink != "") {
    home.file."Nextcloud" = {
      target = "Nextcloud";
      source = config.lib.file.mkOutOfStoreSymlink cfg.symlink;
    };
  };
}
