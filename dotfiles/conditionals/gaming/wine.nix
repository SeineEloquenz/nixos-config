{ config, pkgs, lib, ... }:

{
  environment.systemPackages = with pkgs; [
    wineWowPackages.stagingFull
  ];

  xdg.mime.removedAssociations."application/pdf" = "wine-extension-pdf.desktop";
}
