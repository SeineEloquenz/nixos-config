{ config, pkgs, lib, ... }:

{
  options.services.nextcloud-client = {
    symlink = lib.mkOption { type = lib.types.str; default = ""; };
  };

  config = lib.mkIf (config.services.nextcloud-client.symlink != "") {
    home.file."Nextcloud".target = lib.hm.file.mkOutOfStoreSymlink config.programs.nextcloud-client.symlink;
  };
}
