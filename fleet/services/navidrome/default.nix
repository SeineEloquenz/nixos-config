{ config, pkgs, lib, ... }:
let

  user = "alexa";

  domain = "matrix.mondcarion.group";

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
    name = "secrets.yaml";
    user = "navidrome";
    group = "navidrome";
    destDir = spotdlDataFolder;
    keyFile = "/home/${user}/.fleet/secrets/navidrome/matrix-spotdl-secrets.yaml";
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
      homeserver = "https://${domain}";
      localpart = "matrix-spotdl";
      account_storage_path = "${spotdlDataFolder}/account";
      output = "${musicFolder}/{artist}/{album}/{title} - {artist}.{output-ext}";
      num_threads = 12;
    };
    secretsFile = "${spotdlDataFolder}/secrets.yaml";
    stateFile = "${spotdlDataFolder}/state.yaml";
  };
}
