{ config, osConfig, lib, pkgs, ... }:

let

  theming = config.theming;

  themeOption = lib.mkOption {
    type = lib.types.submodule {
      options = {
        name = lib.mkOption {
          type = lib.types.str;
        };
        package = lib.mkOption {
          type = lib.types.package;
        };
      };
    };
  };

  fontSetting = "${theming.font.name} ${toString theming.font.size}";

in {

  options.theming = {
    enable = lib.mkOption {
      type = lib.types.bool;
    };
    wallpaper = lib.mkOption {
      type = lib.types.path;
    };
    cursorTheme = themeOption;
    iconTheme = themeOption;
    font = lib.mkOption {
      type = lib.types.submodule {
        options = {
          name = lib.mkOption {
            type = lib.types.str;
          };
          package = lib.mkOption {
            type = lib.types.package;
          };
          size = lib.mkOption {
            type = lib.types.int;
          };
        };
      };
    };
  };

  config = lib.mkIf config.theming.enable {

    home.file.".face".source = osConfig.users.users.${config.home.username}.icon;

    home.pointerCursor = {
      enable = true;
      name = theming.cursorTheme.name;
      package = theming.cursorTheme.package;
      size = 24;
      gtk.enable = true;
    };

    gtk = with theming; {
      enable = true;
      inherit iconTheme font;
    };

    dconf.settings = {

      "org/gnome/desktop/background" = {
        picture-uri = "file://${theming.wallpaper}";
        picture-uri-dark = "file://${theming.wallpaper}";
      };

      "org/gnome/desktop/interface" = {
        document-font-name = "${fontSetting}";
      };

      "org/gnome/desktop/wm/preferences" = {
        button-layout = "appmenu:minimize,maximize,close";
        titlebar-font = "${fontSetting}";
      };
    };
  };
}
