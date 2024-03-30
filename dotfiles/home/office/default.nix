{ pkgs
, ...}:

{
  home.packages = with pkgs; [
    gimp
    inkscape
    imagemagick
    libreoffice-fresh
    pdfarranger
    rnote
  ];
}
