{ config, osConfig, lib, pkgs, ... }:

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

  fontSetting = "${theming.font.name} ${toString theming.font.size}";

in {

  options.theming = with types; {
    enable = mkOption {
      type = bool;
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
    font = mkOption {
      type = types.submodule {
        options = {
          name = mkOption {
            type = types.str;
          };
          package = mkOption {
            type = types.package;
          };
          size = mkOption {
            type = types.int;
          };
        };
      };
    };
  };

  config = mkIf config.theming.enable {

    qt = {
      enable = true;
      style.name = "kvantum";
      platformTheme.name = "qt5ct";
    };

    home.file.".face".source = osConfig.users.users.${config.home.username}.icon;

    xdg.configFile."Kvantum/kvantum.kvconfig".text = ''
      [General]
      theme=${theming.qtTheme.kvantumName}
    '';

    gtk = with theming; {
      enable = true;
      theme = gtkTheme;
      gtk4.theme = gtkTheme;
      inherit cursorTheme iconTheme font;
    };

    xdg.configFile."gtk-4.0/gtk.css".source = "${themeEnv theming.gtkTheme}/share/themes/${theming.gtkTheme.name}/gtk-4.0/gtk.css";
    xdg.configFile."gtk-4.0/assets" = {
      source = "${themeEnv theming.gtkTheme}/share/themes/${theming.gtkTheme.name}/gtk-4.0/assets";
      recursive = true;
    };

    home.packages = with pkgs; [
      libsForQt5.qtstyleplugin-kvantum
      qt6Packages.qtstyleplugin-kvantum
      theming.qtTheme.package
      libsForQt5.qt5ct
      qt6Packages.qt6ct
    ];

    dconf.settings = {
      "org/gnome/shell/extensions/user-theme" = {
        name = theming.gtkTheme.name;
      };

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
