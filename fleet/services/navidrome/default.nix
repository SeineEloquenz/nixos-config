{ homeserverUrl }:

{ config, pkgs, lib, ... }:
let

  ffmpeg = pkgs.ffmpeg-headless;

  musicFolder = "/var/lib/navidrome/music";
in
{
  deployment.keys.navidrome-env = {
    name = "navidrome.env";
    user = "navidrome";
    group = "navidrome";
    destDir = "/etc";
    keyCommand = lib.fleet.mkKey "navidrome/env";
  };

  networking.firewall.allowedTCPPorts = [ 4533 5000 ];

  services.navidrome.enable = true;

  users.users.navidrome = {
    home = "/home/navidrome";
    createHome = true;
    group = "navidrome";
    isSystemUser = true;
  }; 
  users.groups.navidrome = {
    members = [ "alexa" ];
  };

  systemd.services.navidrome = let
    settings = {
      MusicFolder = "${musicFolder}";
      ScanSchedule = "@every 5m";
      Address = "0.0.0.0";
      Port = 4533;
      TranscodingCacheSize = "2GB";
    };

    navidromeConfig = builtins.toFile "navidrome.json" (builtins.toJSON (settings // {
      Spotify.ID = "@spotifyId@";
      Spotify.Secret = "@spotifySecret@";
    }));

    navidrome-secrets = pkgs.writeShellScript "navidrome-secrets" ''
      ${pkgs.gnused}/bin/sed -e "s/@spotifyId@/$CLIENT_ID/" -e "s/@spotifySecret@/$CLIENT_SECRET/" \
        ${navidromeConfig} > /var/lib/navidrome/navidrome.json
    '';
  in {
    serviceConfig = {
      EnvironmentFile = "/etc/navidrome.env";
      ExecStartPre = navidrome-secrets;
      ExecStart = lib.mkForce ''
        ${lib.getExe pkgs.navidrome} --configfile navidrome.json
      '';
      User = "navidrome";
    };
  };

  environment.systemPackages = [
    ffmpeg
    pkgs.somedl
  ];

  systemd.services.somedl-web = {
    description = "somedl-web | Download spotify songs from the web";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    path = [ pkgs.ffmpeg-headless ];

    serviceConfig = {
      ExecStart = "${pkgs.somedl}/bin/somedl web --host \"0.0.0.0\"";
      User = "navidrome";
      Type = "simple";
      KillMode = "process";
      Restart = "on-failure";

      StateDirectory = "somedl-web";
      WorkingDirectory = "/var/lib/somedl-web";
    };
  };
}
