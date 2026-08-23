{ pkgs
, ...}:
{
  home.packages = with pkgs; [
    android-tools
    android-studio
    nix-prefetch-git
    imagemagick
    ghostscript #Because the imagemagick package is broken and misses ghostscript
  ];
}
