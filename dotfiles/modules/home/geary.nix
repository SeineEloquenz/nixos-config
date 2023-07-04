{ config, lib, pkgs, osConfig, ... }:

with lib;

let

  mkGearyConf = name: {
    name = "geary-" + name;
    value = {
      path = "/home/${config.home.username}/.config/geary/${name}/geary.ini";
      sopsFile = ./../../secrets/geary/${name}.ini;
      format = "ini";
    };
  };

  confs = listToAttrs (map mkGearyConf config.programs.geary.keys);

in {

  options.programs.geary = {
    keys = mkOption {
      type = types.listOf types.str;
      default = {};
    };
  };

  config = lib.mkIf osConfig.programs.geary.enable {
    sops.secrets = confs;
  };
}
