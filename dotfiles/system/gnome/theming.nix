{ config, lib, pkgs, ... }:

with lib;

let
  buildVars = themeName: {
    QT_STYLE_OVERRIDE = "kvantum";
#    GTK_THEME = themeName;
  };

in {

  options.theming = with types; {
    enable = mkOption {
      type = bool;
    };
  };

  config = mkIf config.theming.enable {

    environment = {
      systemPackages = with pkgs; [ qt5ct libsForQt5.qtstyleplugin-kvantum ];

      variables = mkForce {
        QT_STYLE_OVERRIDE = "kvantum";
        QT_QPA_PLATFORMTHEME = "qt5ct";
      };
    };

  };
}
