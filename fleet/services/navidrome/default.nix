{ homeserverUrl }:

{ config, pkgs, lib, ... }:
let

  spotdlDataFolder = "/var/lib/matrix-spotdl";
  musicFolder = "/var/lib/navidrome/music";
in
{
  deployment.keys.matrix-spotdl-secrets = {
    name = "secrets.json";
    user = "navidrome";
    group = "navidrome";
    destDir = spotdlDataFolder;
    keyFile = lib.fleet.mkKeyFile "navidrome/matrix-spotdl-secrets.json";
  };

  networking.firewall.allowedTCPPorts = [ 4533 8800 ];

  services.navidrome = {
    enable = true;
    settings = {
      MusicFolder = "${musicFolder}";
      ScanSchedule = "@every 5m";
      Address = "0.0.0.0";
      Port = 4533;
    };
  };

  users.users.navidrome = {
    home = "/home/navidrome";
    createHome = true;
    group = "navidrome";
    isSystemUser = true;
  }; 
  users.groups.navidrome = {};

  systemd.services.navidrome = {
    serviceConfig = {
      User = "navidrome";
    };
  };

  systemd.services.spotdl-web = {
    description = "matrix-spotdl | A minimalistic Spotify-downloading bot controlled via [matrix]";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      ExecStart = "${pkgs.spotdl}/bin/spotdl web --host \"0.0.0.0\" --keep-alive --web-use-output-dir --output \"${musicFolder}/{artist}/{album}/{title} - {artist}.{output-ext}\"";
      User = "navidrome";
      Type = "simple";
      KillMode = "process";
      Restart = "on-failure";

      StateDirectory = "spotdl-web";
      WorkingDirectory = "/var/lib/spotdl-web";
    };
  };

  services.matrix-spotdl = {
    enable = true;
    user = "navidrome";
    config = {
      homeserver = "https://${homeserverUrl}";
      localpart = "matrix-spotdl";
      account_storage_path = "${spotdlDataFolder}/account";
      output = "${musicFolder}/{artist}/{album}/{title} - {artist}.{output-ext}";
      num_threads = 12;
      subscription_update_timer = 60;
    };
    secretsFile = "${spotdlDataFolder}/secrets.json";
    stateDir = spotdlDataFolder;
  };
}
