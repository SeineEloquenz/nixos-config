{ lib, pkgs, ... }:
let
  musicFolder = "/var/lib/navidrome/music";
in
{
  services.navidrome.enable = true;
  services.navidrome.package = pkgs.navidrome-dl;

  services.navidrome.settings = {
    MusicFolder = musicFolder;
    ScanSchedule = "@every 5m";
    Address = "127.0.0.1";
    Port = 4533;
    TranscodingCacheSize = "2GB";
    DL.SomedlURL = "http://127.0.0.1:5000";
    Plugins.Enabled = false;
  };

  environment.systemPackages = [
    pkgs.ffmpeg-headless
    pkgs.somedl
  ];

  systemd.services.somedl-web = {
    description = "somedl-web | Download spotify songs from the web";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    path = [ pkgs.ffmpeg-headless ];

    environment.HOME = "/var/lib/somedl-web";

    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.somedl} web --host 127.0.0.1";
      User = "navidrome";
      Restart = "on-failure";

      StateDirectory = "somedl-web";
      WorkingDirectory = "/var/lib/somedl-web";
    };
  };
}
