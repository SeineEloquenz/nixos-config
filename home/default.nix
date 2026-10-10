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
    photoloc
    wa-restore-exif

    traderepublic-to-ghostfolio

    eyedropper
    file-roller
    flare-signal
    foliate
    fractal
    gelly
    gnome-network-displays
    orca-slicer
    ausweisapp
    rquickshare
    typesetter
    tor-browser
    tuba
    warp
  ];

  programs.nix-index.enable = true;
  programs.nix-index-database.comma.enable = true;
}
