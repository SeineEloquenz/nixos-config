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
  user = "matrix-synapse";
  secretDir = "/etc/matrix-secrets";
  baseUrl = "https://matrix.${domain}";

  bridgeSettings = {
    encryption = {
      allow = true;
      default = true;
      allow_key_sharing = true;
    };

    backfill.enable = true;

    bridge_matrix_leave = false;

    permissions = {
      "@seine:${domain}" = "admin";
    };
  };
in
{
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
    mautrix-telegram-env = {
      name = "mautrix-telegram.env";
      user = "mautrix-telegram";
      group = "mautrix-telegram";
      destDir = "/etc";
      keyFile = lib.fleet.mkKeyFile "matrix/mautrix-telegram.env";
    };
  };

  networking.firewall.allowedTCPPorts = [ listenPort ];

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
        # The registration file is automatically generated after starting the
        # appservice for the first time.
        # cp /var/lib/mautrix-telegram/telegram-registration.yaml \
        #   /var/lib/matrix-synapse/
        # chown matrix-synapse:matrix-synapse \
        #   /var/lib/matrix-synapse/telegram-registration.yaml
        "/var/lib/matrix-synapse/telegram-registration.yaml"
      ];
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

  # Bridges Configuration

  services.signald.enable = true;
  systemd.services.matrix-as-signal = {
    requires = [ "signald.service" ];
    after = [ "signald.service" ];
    unitConfig = {
#      JoinsNamespaceOf = "signald.service";
    };
    path = [
      pkgs.ffmpeg # voice messages need `ffmpeg`
    ];
    serviceConfig = {
      # Work around https://gitlab.com/coffeetables/nix-matrix-appservices/-/issues/13
      User = lib.mkForce config.services.signald.user;
      Group = lib.mkForce config.services.signald.group;
    };
  };
  users.users.matrix-synapse.extraGroups = [ "signald" ];

  services.matrix-appservices = {
    addRegistrationFiles = true;

    homeserverDomain = config.services.matrix-synapse.settings.server_name;
    homeserverURL = config.services.matrix-synapse.settings.public_baseurl;

    services = {

      whatsapp = {
        port = 29183;
        format = "mautrix-go";
        package = pkgs.mautrix-whatsapp;
        settings = {
          bridge = bridgeSettings // {
            displayname_template = "{{if .FullName}}{{.FullName}}{{else if .PushName}}{{.PushName}}{{else if .BusinessName}}{{.BusinessName}}{{else}}{{.JID}}{{end}} (WA)";
            enable_status_broadcast = false;
            history_sync = {
              request_full_sync = true;
              max_initial_conversations = 50;
              message_count = -1;
            };
          };
        };
      };

      signal = {
        port = 29184;
        format = "mautrix-python";
        package = pkgs.mautrix-signal.overrideAttrs (_: { buildInputs = [ pkgs.python3.pkgs.aiosqlite ]; });
        serviceConfig = {
          StateDirectory = [ "matrix-as-signal" "signald" ];
          SupplementaryGroups = [ "signald" ];
        };
        settings = {
          bridge = bridgeSettings // {
            displayname_preference = [ "full_name" "phone" ];
            contact_list_names = "allow";
          };
          signal = {
            socket_path = config.services.signald.socketPath;
            outgoing_attachment_dir = "/var/lib/signald/tmp";
          };
        };
      };

    };
  };


  # Telegram Bridge
  services.mautrix-telegram = {
    enable = true;

    environmentFile = "/etc/mautrix-telegram.env";

    settings = {
      homeserver = {
        address = "http://localhost:8008";
        domain = domain;
      };
      appservice = {
        provisioning.enabled = false;
        id = "telegram";
        public = {
          enabled = true;
          prefix = "/public";
          external = "http://${domain}:8080/public";
        };
      };
      bridge = bridgeSettings // {
        displayname_preference = [
          "full name"
          "username"
          "phone number"
        ];

        relaybot.authless_portals = false;
        backfill.normal_groups = true;

        # Animated stickers conversion requires additional packages in the
        # service's path.
        # If this isn't a fresh installation, clearing the bridge's uploaded
        # file cache might be necessary (make a database backup first!):
        # delete from telegram_file where \
        #   mime_type in ('application/gzip', 'application/octet-stream')
        animated_sticker = {
          target = "gif";
          args = {
            width = 256;
            height = 256;
            fps = 30;               # only for webm
            background = "020202";  # only for gif, transparency not supported
          };
        };
      };
    };
  };

  systemd.services.mautrix-telegram.path = with pkgs; [
    lottieconverter  # for animated stickers conversion, unfree package
    ffmpeg           # if converting animated stickers to webm (very slow!)
  ];
}
