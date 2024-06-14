{ config, pkgs, ... }:

{
  xdg.hideDesktop = [ "kvantummanager" "qt5ct" "qt6ct" ];

  theming = {
    enable = true;

    wallpaper = ../../files/wallpaper.png;

    qtTheme = {
      name = "Orchis-Dark-Solid";
      kvantumName = "Orchis-dark-solid";
      package = pkgs.orchis-kde;
    };

    gtkTheme = {
      name = "Orchis-Pink-Dark-Compact";
      package = pkgs.orchis-gtk.pink;
    };

    cursorTheme = {
      name = "Numix-Cursor";
      package = pkgs.numix-cursor-theme;
    };

    iconTheme = {
      name = "Tela-dark";
      package = pkgs.tela-icon-theme;
    };

    font = {
      name = "Montserrat Semi-Bold";
      package = pkgs.montserrat;
      size = 10;
    };
  };
}
