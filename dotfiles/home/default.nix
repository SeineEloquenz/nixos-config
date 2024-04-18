{ stateVersion, ... }:

{ config, pkgs, ... }:
{

  imports = [
    ./bitwarden.nix
    ./dev
    ./gaming
    ./office
    ./texlive
    ./firefox.nix
    ./shell
    ./fleet.nix
    ./geary.nix
    ./git.nix
    ./idrac.nix
    ./gnome
    ./ssh.nix
  ];

  home.stateVersion = stateVersion;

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
    cacheHost = "nix-cache.i.eloque.nz";
    cacheUrl = "http://nix-cache.i.eloque.nz";
  };

  services.nextcloud-client = {
    enable = true;
    startInBackground = true;
  };

  # Workaround for too early starting nextcloud service
  systemd.user.services.nextcloud-client-workaround = {
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash -c '${pkgs.coreutils}/bin/sleep 30; ${pkgs.systemd}/bin/systemctl restart --user nextcloud-client'";
    };
    Install = { WantedBy = [ "default.target" ]; };
  };

  home.packages = with pkgs; [
    neofetch
    photoloc
    wa-restore-exif
    sublime-music
    fractal
    freetube
    webcord
    AusweisApp2
    tor-browser-bundle-bin
  ];

  programs.nix-index.enable = true;
}
