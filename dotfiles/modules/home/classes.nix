{ osConfig
, lib
, pkgs
, ... }:

{
  config = lib.mkMerge [
    (lib.mkIf (osConfig.deviceClass == "mobile") (lib.mkMerge [
      (lib.mkIf osConfig.services.xserver.desktopManager.gnome.enable {
        # Gnome Extensions
        dconf.settings = {
          "org/gnome/shell" = {
            enabled-extensions = [
              "screen-rotate@shyzus.github.io"
            ];
          };
        };

        home.packages = with pkgs.gnomeExtensions; [ screen-rotate ];
      })
    ]))
  ];
}
