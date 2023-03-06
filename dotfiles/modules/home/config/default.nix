{ config, pkgs, lib, inputs, ... }:

let

  cfg = config.programs.configHelper;

  configHelper = pkgs.callPackage ./configHelper { dotfilesDir = cfg.dotfilesDir; cacheHost = cfg.cacheHost; cacheUrl = cfg.cacheUrl; };

in

{

  options.programs.configHelper = with lib; {
    enable = mkOption {
      type = types.bool;
      default = false;
    };
    dotfilesDir = mkOption {
      type = types.str;
    };
    cacheHost = mkOption {
      type = types.str;
    };
    cacheUrl = mkOption {
      type = types.str;
    };
  };

  config = lib.mkIf cfg.enable {
    
    home.packages = [
      configHelper
    ];
  };
}
