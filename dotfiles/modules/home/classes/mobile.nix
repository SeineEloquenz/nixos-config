{ osConfig, lib, pkgs, ... }:

let
  gnomeEnabled = osConfig.services.xserver.desktopManager.gnome.enable;
in
{
  config = lib.mkIf (osConfig.deviceClass == "mobile") {

    # Gnome Extensions
    dconf.settings = lib.mkIf gnomeEnabled {
      "org/gnome/shell" = {
        enabled-extensions = [
          "screen-rotate@shyzus.github.io"
        ];
      };
    };

    home.packages = if gnomeEnabled then with pkgs.gnomeExtensions; [
      screen-rotate
    ] else [];
  };
}
