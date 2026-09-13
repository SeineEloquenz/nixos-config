{ pkgs
, ...}:

{
  home.packages = with pkgs; [
    inkscape
    imagemagick
    abiword
    gnumeric
    pdfarranger
  ];
}
