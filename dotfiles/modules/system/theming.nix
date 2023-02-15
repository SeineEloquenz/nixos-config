{ config, lib, pkgs, ... }:

{

  options.theming = with lib; {
    enable = mkOption {
      type = types.bool;
    };
  };

  config = lib.mkIf config.theming.enable {

    environment = {
      systemPackages = with pkgs; [ qt5ct libsForQt5.qtstyleplugin-kvantum ];

      variables = lib.mkForce {
        QT_STYLE_OVERRIDE = "kvantum";
        QT_QPA_PLATFORMTHEME = "qt5ct";
      };
    };

  };
}
