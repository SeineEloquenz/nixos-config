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

  sops = {
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    defaultSopsFile = ./../secrets/secrets.yaml;
  };

  home.sessionVariables.SOPS_AGE_KEY_CMD = lib.getExe (pkgs.writeShellApplication {
    name = "sops-age-key";
    runtimeInputs = [ config.programs.rbw.package ];
    # sops runs this with stdin on /dev/null, so pinentry needs the terminal reattached.
    text = ''
      if (: </dev/tty) 2>/dev/null; then exec </dev/tty; fi
      rbw get "sops key pq"
    '';
  });

  home.packages = with pkgs; [
    photoloc
    wa-restore-exif

    eyedropper
    file-roller
    flare-signal
    foliate
    fractal
    gelly
    gnome-network-displays
    packet
    typesetter
    tor-browser
    tuba
    warp
  ];

  programs.nix-index.enable = true;
  programs.nix-index-database.comma.enable = true;
}
