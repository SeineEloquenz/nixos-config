{ config, pkgs, ... }:
{

  imports = [
    ./bitwarden.nix
    ./firefox.nix
    ./git.nix
    ./gnome
    ./ssh.nix
    ./zsh
  ];

  home.username = "alexa";
  home.homeDirectory = "/home/alexa";

  nixpkgs.config.allowUnfree = true;
  xdg.configFile."nixpkgs/config.nix".text = ''
    { allowUnfree = true; }
  '';

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  sops = {
    age.keyFile = "/home/${config.home.username}/.config/sops/age/keys.txt";
    defaultSopsFile = ./../secrets/secrets.yaml;
  };

  programs.nix-index.enable = true;
}
