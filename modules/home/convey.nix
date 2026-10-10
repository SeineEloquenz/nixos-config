{ config, lib, pkgs, ... }:

with lib;

let

  cfg = config.programs.convey;

  mkConveyConf = name: {
    name = "convey-" + name;
    value = {
      path = "${config.home.homeDirectory}/.config/convey/${name}/convey.ini";
      sopsFile = ./../../secrets/convey/${name}.ini;
      format = "ini";
    };
  };

  confs = listToAttrs (map mkConveyConf cfg.keys);

in {

  options.programs.convey = {
    enable = mkEnableOption "Convey, a GNOME mail client";
    package = mkPackageOption pkgs "convey" { };
    keys = mkOption {
      type = types.listOf types.str;
      default = [];
    };
  };

  config = mkIf cfg.enable {
    home.packages = [ cfg.package ];
    sops.secrets = confs;
  };
}
