{ config, pkgs, ... }:

{

  imports = [
    ./dconf/shell.nix
    ./dconf/apps.nix
    ./extensions.nix
    ./terminal.nix
    ./scaling.nix
  ];

  theming = {
    enable = true;

    wallpaper = ../../files/wallpaper.png;

    qtTheme = {
      name = "Layan-Dark";
      kvantumName = "LayanSolidDark";
      package = pkgs.layan-kde;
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
      name = "Montserrat SemiBold";
      package = pkgs.montserrat;
    };
  };
}
