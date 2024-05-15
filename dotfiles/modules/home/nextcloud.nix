{ config, pkgs, lib, ... }:

let
  cfg = config.services.nextcloud-client;

  mkSymlink = name: {
    name = name;
    value = {
      target = name;
      source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Nextcloud/${name}";
    };
  };
  mkSymlinks = symlinks: lib.listToAttrs (map mkSymlink symlinks);
in
{
  options.services.nextcloud-client = {
    symlink = lib.mkOption { type = lib.types.str; default = ""; };
    homeSymlinks = lib.mkOption { type = lib.types.listOf lib.types.str; default = []; };
  };

  config = lib.mkIf cfg.enable {

    home.packages = [ pkgs.nextcloud-client ];

    home.file = let
      nextcloudLink = if (cfg.symlink == "") then {} else {
        Nextcloud = {
          target = "Nextcloud";
          source = config.lib.file.mkOutOfStoreSymlink cfg.symlink;
        };
      };
    in (mkSymlinks cfg.homeSymlinks) // nextcloudLink;
  };
}
