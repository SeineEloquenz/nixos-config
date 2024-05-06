{ pkgs
, ...}:
{
  imports = [
    ./vscode.nix
  ];

  home.packages = with pkgs; [
    emblem
    nix-prefetch-git
    imagemagick
    watson
  ];
}
