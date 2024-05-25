{ config
, pkgs
, lib
, ... }:

let
  bridgeSettings = {
    encryption = {
      allow = true;
      default = true;
      require = true;
      allow_key_sharing = true;
      delete_keys = {
        dont_store_outbound = true;
        ratchet_on_decrypt = true;
        delete_fully_used_on_decrypt = true;
        delete_prev_on_new_session = true;
        delete_on_device_delete = true;
        periodically_delete_expired = true;
        delete_outdated_inbound = true;
      };
      verification_levels = {
        receive = "cross-signed-tofu";
        send = "cross-signed-tofu";
        share = "cross-signed-tofu";
      };
    };

    caption_in_message = true;
    delivery_receipts = true;

    backfill.enable = true;
    history_sync.request_full_sync = true;
    history_sync.message_count = -1;

    federate_rooms = false;
    bridge_matrix_leave = false;

    permissions = {
      "@seine:eloque.nz" = "admin";
    };

    relay.enabled = false;
  };

  homeserverSettings = {
    address = "http://127.0.0.1:8008";
    async_media = true;
  };
in
{
  deployment.keys.mautrix-signal-env = {
    name = "mautrix-signal.env";
    user = "mautrix-signal";
    group = "mautrix-signal";
    destDir = "/etc";
    keyFile = lib.fleet.mkKeyFile "matrix/mautrix-signal.env";
  };

  services.mautrix-signal = {
    enable = true;
    registerToSynapse = true;
    environmentFile = "/etc/mautrix-signal.env";

    settings = {
      bridge = bridgeSettings //{
        displayname_template = "{{if .ContactName}}{{.ContactName}}{{else if .ProfileName}}{{.ProfileName}}{{else}}{{.UUID}}{{end}} (Signal)";
      };
      homeserver = homeserverSettings;
    };
  };

  deployment.keys.mautrix-whatsapp-env = {
    name = "mautrix-whatsapp.env";
    user = "mautrix-whatsapp";
    group = "mautrix-whatsapp";
    destDir = "/etc";
    keyFile = lib.fleet.mkKeyFile "matrix/mautrix-whatsapp.env";
  };

  services.mautrix-whatsapp = {
    enable = true;
    environmentFile = "/etc/mautrix-whatsapp.env";

    settings = {
      bridge = bridgeSettings // {
        displayname_template = "{{if .FullName}}{{.FullName}}{{else if .PushName}}{{.PushName}}{{else if .BusinessName}}{{.BusinessName}}{{else}}{{.JID}}{{end}} (WA)";
        enable_status_broadcast = false;
        extev_polls = true;
      };
      homeserver = homeserverSettings;
    };
  };

  services.matrix-synapse = {
    settings.app_service_config_files = [
      "/var/lib/mautrix-whatsapp/whatsapp-registration.yaml"
    ];
  };
  systemd.services.matrix-synapse.serviceConfig.SupplementaryGroups = [ "mautrix-whatsapp" ];

  systemd.services.mautrix-whatsapp.preStart = let
    settingsFile = "/var/lib/mautrix-whatsapp/config.json";
    settingsFileUnsubstituted = settingsFormat.generate "mautrix-whatsapp-config-unsubstituted.json" config.services.mautrix-whatsapp.settings;
    settingsFormat = pkgs.formats.json {};
    registrationFile = "/var/lib/mautrix-whatsapp/whatsapp-registration.yaml";
  in ''
    # substitute the settings file by environment variables
    # in this case read from EnvironmentFile
    test -f '${settingsFile}' && rm -f '${settingsFile}'
    old_umask=$(umask)
    umask 0177
    ${pkgs.envsubst}/bin/envsubst \
      -o '${settingsFile}' \
      -i '${settingsFileUnsubstituted}'
    umask $old_umask

    # generate the appservice's registration file if absent
    if [ ! -f '${registrationFile}' ]; then
      ${pkgs.mautrix-whatsapp}/bin/mautrix-whatsapp \
        --generate-registration \
        --config='${settingsFile}' \
        --registration='${registrationFile}'
    fi
    chmod 640 ${registrationFile}

    umask 0177
    # 1. Overwrite registration tokens in config
    # 2. If environment variable MAUTRIX_SIGNAL_BRIDGE_LOGIN_SHARED_SECRET
    #    is set, set it as the login shared secret value for the configured
    #    homeserver domain.
    ${pkgs.yq}/bin/yq -s '.[0].appservice.as_token = .[1].as_token
      | .[0].appservice.hs_token = .[1].hs_token
      | .[0]
      | if env.MAUTRIX_WHATSAPP_BRIDGE_LOGIN_SHARED_SECRET then .bridge.login_shared_secret_map.[.homeserver.domain] = env.MAUTRIX_WHATSAPP_BRIDGE_LOGIN_SHARED_SECRET else . end' \
      '${settingsFile}' '${registrationFile}' > '${settingsFile}.tmp'
    mv '${settingsFile}.tmp' '${settingsFile}'
    umask $old_umask
  '';
}
