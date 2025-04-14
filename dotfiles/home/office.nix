{ pkgs
, ...}:

{
  home.packages = with pkgs; [
    pinta
    inkscape
    imagemagick
    abiword
    gnumeric
    pdfarranger
    rnote
  ];
}
