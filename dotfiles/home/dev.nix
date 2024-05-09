{ pkgs
, ...}:
{
  home.packages = with pkgs; [
    nix-prefetch-git
    imagemagick
    ghostscript #Because the imagemagick package is broken and misses ghostscript
  ];
}
