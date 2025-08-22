{ username, stateVersion, ... }:

{ config, lib, pkgs, ... }:
{
  imports = lib.mine.importAll ./.;

  home.stateVersion = stateVersion;

  home.username = username;
  home.homeDirectory = "/home/${username}";

  xdg.configFile."nixpkgs/config.nix".text = ''
    { allowUnfree = true; }
  '';

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  sops = {
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    defaultSopsFile = ./../secrets/secrets.yaml;
  };

  home.packages = with pkgs; [
    comma
    nh
    photoloc
    wa-restore-exif

    traderepublic-portfolio-downloader
    traderepublic-to-ghostfolio

    eyedropper
    flare-signal
    foliate
    fractal
    AusweisApp2
    rquickshare
    sublime-music
    televido
    tor-browser
    tuba
    warp
  ];

  programs.nix-index.enable = true;
}
