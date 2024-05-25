{ homeserverUrl }:

{ config, pkgs, lib, ... }:
let

  spotdlDataFolder = "/var/lib/matrix-spotdl";
  musicFolder = "${datamnt}/music";
  datamnt = "/mnt/data";
in
{
  fileSystems."${datamnt}" = {
    device = "/dev/sdb";
    fsType = "ext4";
  };

  deployment.keys.matrix-spotdl-secrets = {
    name = "secrets.json";
    user = "navidrome";
    group = "navidrome";
    destDir = spotdlDataFolder;
    keyFile = lib.fleet.mkKeyFile "navidrome/matrix-spotdl-secrets.json";
  };

  networking.firewall.allowedTCPPorts = [ 4533 ];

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

  services.matrix-spotdl = {
    enable = true;
    user = "navidrome";
    config = {
      homeserver = "https://${homeserverUrl}";
      localpart = "matrix-spotdl";
      account_storage_path = "${spotdlDataFolder}/account";
      output = "${musicFolder}/{artist}/{album}/{title} - {artist}.{output-ext}";
      num_threads = 12;
      subscription_update_timer = 15;
    };
    secretsFile = "${spotdlDataFolder}/secrets.json";
    stateDir = spotdlDataFolder;
  };
}
