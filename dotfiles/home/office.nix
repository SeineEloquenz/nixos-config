{ pkgs
, ...}:

{
  home.packages = with pkgs; [
    gimp
    inkscape
    imagemagick
    abiword
    gnumeric
    pdfarranger
    rnote
  ];
}
