{ config, pkgs, ...}:
{
  fonts.packages = with pkgs; [
    noto-fonts
    roboto
    roboto-mono
    montserrat
    nerd-fonts.roboto-mono
  ];

  fonts.enableDefaultPackages = true;

  fonts.fontconfig.defaultFonts = {
    monospace = ["RobotoMono Nerd Font"];
    sansSerif = ["Montserrat Bold"];
    serif = ["Noto Serif"];
  };
}
