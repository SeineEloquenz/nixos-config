{ config, pkgs, ... }:

{
  xdg.hideDesktop = [ "kvantummanager" "qt5ct" "qt6ct" ];

  neotinea = {
    enable = true;
    accent = "pink";
    # extensions.nix already enables user-theme
    shell.enableExtension = false;
    shell.activitiesIcon = "nixos";
  };

  theming = {
    enable = true;

    wallpaper = ../../files/wallpaper.png;

    qtTheme = {
      name = "Orchis-Dark-Solid";
      kvantumName = "Orchis-dark-solid";
      package = pkgs.orchis-kde;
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
