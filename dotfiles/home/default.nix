{ config, pkgs, ... }:
{

  imports = [
    ./bitwarden.nix
    ./firefox.nix
    ./git.nix
    ./idrac.nix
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

  programs.configHelper = {
    enable = true;
    dotfilesDir = config.home.homeDirectory + "/.dotfiles";
    cacheHost = "nix-cache";
    cacheUrl = "http://nix-cache.internal.mondcarion.group:5000";
  };

  services.nextcloud-client = {
    enable = true;
    startInBackground = true;
  };

  home.packages = with pkgs; [
    schildichat-desktop
    sublime-music
    webcord
    fragments
    AusweisApp2
    tor-browser-bundle-bin
  ];

  programs.nix-index.enable = true;
}
