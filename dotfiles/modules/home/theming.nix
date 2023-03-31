{ config, lib, pkgs, ... }:

with lib;

let

  theming = config.theming;

  themeEnv = theme: pkgs.buildEnv {
    name = "${theme.name}-env";
    paths = [
      theme.package
      (pkgs.runCommand "wallpaper" {} ''
        mkdir -p $out/share/themes/${theme.name}/gnome-shell/assets
        ln -s ${theming.wallpaper} $out/share/themes/${theme.name}/gnome-shell/assets/background.png
      '')
    ];
  };

  themeOption = mkOption {
    type = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
        };
        package = mkOption {
          type = types.package;
        };
      };
    };
  };

in {

  options.theming = with types; {
    enable = mkOption {
      type = bool;
    };
    avatar = mkOption {
      type = path;
    };
    wallpaper = mkOption {
      type = path;
    };
    gtkTheme = themeOption;
    cursorTheme = themeOption;
    iconTheme = themeOption;
    qtTheme = mkOption {
      type = types.submodule {
        options = {
          name = mkOption {
            type = types.str;
          };
          kvantumName = mkOption {
            type = types.str;
          };
          package = mkOption {
            type = types.package;
          };
        };
      };
    };
    font = themeOption;
  };

  config = mkIf config.theming.enable {

    qt.enable = true;
    qt.style = {
      name = "kvantum";
    };

    home.file.".face".source = theming.avatar;

    xdg.configFile."Kvantum/kvantum.kvconfig".text = ''
      [General]
      theme=${theming.qtTheme.kvantumName}
    '';

    gtk.enable = true;

    gtk.cursorTheme = theming.cursorTheme;

    gtk.iconTheme = theming.iconTheme;

    gtk.theme = theming.gtkTheme;

    xdg.configFile."gtk-4.0/gtk.css".source = "${themeEnv theming.gtkTheme}/share/themes/${theming.gtkTheme.name}/gtk-4.0/gtk.css";
    xdg.configFile."gtk-4.0/assets" = {
      source = "${themeEnv theming.gtkTheme}/share/themes/${theming.gtkTheme.name}/gtk-4.0/assets";
      recursive = true;
    };

    gtk.font = theming.font;

    home.packages = with pkgs; [
      libsForQt5.qtstyleplugin-kvantum
      theming.qtTheme.package
      libsForQt5.qt5ct
    ];

    dconf.settings = {
      "org/gnome/shell/extensions/user-theme" = {
        name = theming.gtkTheme.name;
      };

      "org/gnome/desktop/background" = {
        picture-uri = "file://${theming.wallpaper}";
        picture-uri-dark = "file://${theming.wallpaper}";
      };

      "org/gnome/desktop/wm/preferences" = {
        button-layout = "appmenu:minimize,maximize,close";
        titlebar-font = "MontSerrat Semi-Bold 11";
      };
    };
  };
}
