{ domain }:

{ config, options, pkgs, lib, ... }:
let
  mkMatrixSecret = { name, keyPath }: {
    sopsFile = lib.mine.secretFile keyPath;
    format = "binary";
    path = "${secretDir}/${name}";
    owner = user;
    group = user;
  };

  metricsPort = 9008;
  listenPort = 8008;
  user = "matrix-synapse";
  secretDir = "/etc/matrix-secrets";
  baseUrl = "https://matrix.${domain}";
in

{
  sops.secrets = {
    matrix-mail = mkMatrixSecret {
      name = "mail.conf";
      keyPath = "matrix/mail.conf";
    };
    matrix-registration-shared-secret = mkMatrixSecret {
      name = "registration-shared-secret";
      keyPath = "matrix/registration-shared-secret";
    };
    oidc-synapse = lib.mine.sso.secret "synapse" // { owner = user; };
  };

  services.fleetTelemetry.scrape.synapse = "127.0.0.1:${toString metricsPort}";

  services.matrix-synapse = {
    enable = true;
    settings = {
      server_name = domain;
      public_baseurl = baseUrl;
      presence.enabled = true;
      report_stats = false;
      encryption_enabled_by_default_for_room_type = "all";

      enable_metrics = true;

      enable_registration = false;

      password_config.enabled = !lib.mine.sso.only;

      oidc_providers = [{
        idp_id = "kanidm";
        idp_name = "OpenID";
        issuer = lib.mine.sso.issuer "synapse";
        client_id = "synapse";
        client_secret_path = config.sops.secrets.oidc-synapse.path;
        scopes = [ "openid" "profile" "email" ];
        pkce_method = "always";
        allow_existing_users = true;
        user_mapping_provider.config = {
          localpart_template = "{{ 'seine' if user.preferred_username == 'seineeloquenz' else user.preferred_username }}";
          display_name_template = "{{ user.name }}";
          email_template = "{{ user.email }}";
        };
      }];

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
        bind_addresses = [ "127.0.0.1" ];
        resources = [{
          names = [ "client" "federation" ];
          compress = false;
        }];
      }
      {
        port = metricsPort;
        tls = false;
        type = "metrics";
        bind_addresses = [ "127.0.0.1" ];
        resources = [ ];
      }];
    };

    extraConfigFiles = [
      "${secretDir}/mail.conf"
    ];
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
