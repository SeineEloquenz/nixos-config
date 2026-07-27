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

  services.navidrome.settings = {
    MusicFolder = "${musicFolder}";
    ScanSchedule = "@every 5m";
    Address = "0.0.0.0";
    Port = 4533;
    TranscodingCacheSize = "2GB";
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

    environment.HOME = "/var/lib/somedl-web";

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
