{ pkgs, ... }:

{
  programs.direnv = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;

    nix-direnv.enable = true;
  };

  programs.vscodium.profiles.default.extensions = with pkgs.vscode-extensions; [ mkhl.direnv ];
}
