{ pkgs
, ...}:
{
  imports = [
    ./vscode.nix
  ];

  home.packages = with pkgs; [
    nix-prefetch-git
    imagemagick
    watson
  ];
}
