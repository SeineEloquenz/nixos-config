{ stateVersion, ... }:

{ config, lib, pkgs, ... }:
{
  imports = lib.mine.importAll ./.;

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
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    defaultSopsFile = ./../secrets/secrets.yaml;
  };

  services.nextcloud-client = {
    enable = true;
    startInBackground = true;
    homeSymlinks = [ "Documents" "Music" "Pictures" "Videos" ];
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
    comma
    nh
    photoloc
    wa-restore-exif
    fractal
    abaddon-wrapped
    AusweisApp2
    televido
    tor-browser
    tuba
    warp
  ];

  programs.nix-index.enable = true;
}
