{ config, pkgs, ... }:

{
  neotinea = {
    enable = true;
    accent = "pink";
    # extensions.nix already enables user-theme
    shell.enableExtension = false;
    shell.activitiesIcon = "nixos";
    firefox.profiles = [ "personal" ];
  };

  theming = {
    enable = true;

    wallpaper = ../../files/wallpaper.png;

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
