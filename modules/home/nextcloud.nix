{ config, lib, ... }:

let
  cfg = config.services.nc-sync;

  mkSymlink = name: {
    name = name;
    value = {
      target = name;
      source = config.lib.file.mkOutOfStoreSymlink "${cfg.localDir}/${name}";
    };
  };
in
{
  options.services.nc-sync.homeSymlinks = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    description = "Folders in the synced directory to link into the home directory.";
  };

  config = lib.mkIf cfg.enable {
    home.file = lib.listToAttrs (map mkSymlink cfg.homeSymlinks);
  };
}
