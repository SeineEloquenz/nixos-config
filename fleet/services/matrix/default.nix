{ domain }:

{ options, config, pkgs, lib, ... }:
let
  mkMatrixSecret = { name, keyFile }: {
    inherit name;
    user = user;
    group = user;
    destDir = secretDir;
    keyFile = lib.fleet.mkKeyFile keyFile;
  };

  listenPort = 8008;
  slidingSyncPort = 8009;
  user = "matrix-synapse";
  secretDir = "/etc/matrix-secrets";
  baseUrl = "https://matrix.${domain}";
in

{
  imports = [ ./bridges.nix ];

  deployment.keys = {
    matrix-mail = mkMatrixSecret {
      name = "mail.conf";
      keyFile = "matrix/mail.conf";
    };
    matrix-turn = mkMatrixSecret {
      name = "turn.conf";
      keyFile = "matrix/turn.conf";
    };
    matrix-registration-shared-secret = mkMatrixSecret {
      name = "registration-shared-secret";
      keyFile = "matrix/registration-shared-secret";
    };
    matrix-doublepuppet-config = mkMatrixSecret {
      name = "doublepuppet.conf";
      keyFile = "matrix/doublepuppet.conf";
    };
    matrix-sliding-sync-env = mkMatrixSecret {
      name = "sliding-sync";
      keyFile = "matrix/sliding-sync";
    };
  };

  networking.firewall.allowedTCPPorts = [ listenPort slidingSyncPort ];

  services.matrix-synapse = {
    enable = true;
    settings = {
      server_name = domain;
      public_baseurl = baseUrl;
      presence.enabled = true;
      report_stats = false;
      encryption_enabled_by_default_for_room_type = "all";

      enable_registration = false;

      registration_shared_secret_path = "${secretDir}/registration-shared-secret";

      database = {
        name = "psycopg2";
        args.user = user;
        args.database = user;
      };

      listeners = [{
        port = listenPort;
        tls = false;
        type = "http";
        x_forwarded = true;
        bind_addresses = [ (lib.fleet.hostIp config.networking.hostName) "127.0.0.1" ];
        resources = [{
          names = [ "client" "federation" ];
          compress = false;
        }];
      }];

      extraConfigFiles = [
        "${secretDir}/mail.conf"
        "${secretDir}/turn.conf"
      ];

      app_service_config_files = [
        "${secretDir}/doublepuppet.conf"
      ];
    };

    sliding-sync = {
      enable = true;
      environmentFile = "${secretDir}/sliding-sync";
      settings = {
        SYNCV3_SERVER = baseUrl;
        SYNCV3_BINDADDR = "${lib.fleet.hostIp config.networking.hostName}:${toString slidingSyncPort}";
      };
    };
  };

  services.postgresql = {
    enable = true;
    initialScript = pkgs.writeText "synapse-init.sql" ''
      CREATE ROLE "${user}" WITH LOGIN;
      CREATE DATABASE "${user}" WITH OWNER "${user}"
        TEMPLATE template0
        LC_COLLATE = "C"
        LC_CTYPE = "C";
    '';
#    identMap = options.services.postgresql.identMap.default + ''
#      # Allow users to login as themselves
#      superuser_map      /^(.*)$   \1
#    '';
  };
}
