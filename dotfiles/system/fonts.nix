{ config, pkgs, ...}:
{
  fonts.packages = with pkgs; [
    noto-fonts
    roboto
    roboto-mono
    emojione
    montserrat
    (nerdfonts.override { fonts = ["RobotoMono"]; })
  ];

  fonts.enableDefaultPackages = true;

  fonts.fontconfig.defaultFonts = {
    monospace = ["RobotoMono Nerd Font"];
    sansSerif = ["Montserrat Bold"];
    serif = ["Noto Serif"];
  };
}
