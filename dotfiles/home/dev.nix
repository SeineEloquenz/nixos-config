{ pkgs
, ...}:
{
  home.packages = with pkgs; [
    android-studio
    nix-prefetch-git
    imagemagick
    ghostscript #Because the imagemagick package is broken and misses ghostscript
  ];
}
