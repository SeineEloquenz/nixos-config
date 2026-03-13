{ homeserverUrl }:

{ config, pkgs, lib, ... }:
let

  ffmpeg = pkgs.ffmpeg-headless;

  spotdl = pkgs.spotdl.override { inherit ffmpeg; };

  spotdlDataFolder = "/var/lib/matrix-spotdl";
  musicFolder = "/var/lib/navidrome/music";

  spotdlDir = "/var/lib/spotdl-web";

  spotdlCommonArgs = [
    "--cache-path" "${spotdlDir}/.cache"
    "--client-id" "$CLIENT_ID"
    "--client-secret" "$CLIENT_SECRET"
    "--output" "\"${musicFolder}/{artist}/{album}/{title} - {artist}.{output-ext}\""
  ];

  spotdlCommonArgsStr = builtins.concatStringsSep " " spotdlCommonArgs;

  spotdlCli = pkgs.writeShellScriptBin "spotdl-web-cli" ''
    set -a
    source ${spotdlDir}/.env
    set +a

    exec ${spotdl}/bin/spotdl "$@" ${spotdlCommonArgsStr}
  '';
in
{
  deployment.keys.matrix-spotdl-secrets = {
    name = "secrets.json";
    user = "navidrome";
    group = "navidrome";
    destDir = spotdlDataFolder;
    keyCommand = lib.fleet.mkKey "navidrome/matrix-spotdl-secrets.json";
  };

  deployment.keys.navidrome-env = {
    name = "navidrome.env";
    user = "navidrome";
    group = "navidrome";
    destDir = "/etc";
    keyCommand = lib.fleet.mkKey "navidrome/env";
  };

  deployment.keys.spotdl-env = {
    name = ".env";
    user = "navidrome";
    group = "navidrome";
    destDir = "/var/lib/spotdl-web";
    keyCommand = lib.fleet.mkKey "navidrome/env";
  };

  networking.firewall.allowedTCPPorts = [ 4533 8800 ];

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
    spotdlCli
    pkgs.somedl
  ];

  systemd.services.spotdl-web = {
    description = "spotdl-web | Download spotify songs from the web";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      ExecStart = "${spotdl}/bin/spotdl web ${spotdlCommonArgsStr} --host \"0.0.0.0\" --keep-alive --web-use-output-dir";
      EnvironmentFile = "${spotdlDir}/.env";
      User = "navidrome";
      Type = "simple";
      KillMode = "process";
      Restart = "on-failure";

      StateDirectory = "spotdl-web";
      WorkingDirectory = "${spotdlDir}";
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
      spotdl_cmd = "${spotdl}/bin/spotdl";
      subscription_update_timer = 360;
    };
    secretsFile = "${spotdlDataFolder}/secrets.json";
    stateDir = spotdlDataFolder;
  };
}
