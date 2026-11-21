{ config, lib, pkgs, ... }:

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

  confs = lib.listToAttrs (map mkConveyConf cfg.keys);

in {

  options.programs.convey = {
    enable = lib.mkEnableOption "Convey, a GNOME mail client";
    package = lib.mkPackageOption pkgs "convey" { };
    keys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    sops.secrets = confs;
  };
}
