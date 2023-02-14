{ config, pkgs, ... }:
{

  imports = [
    ./gnome
    ./ssh.nix
  ];

  sops = {
    age.keyFile = "/home/${config.home.username}/.config/sops/age/keys.txt";
    defaultSopsFile = ./../secrets/secrets.yaml;
  };

  programs.nix-index.enable = true;
}
