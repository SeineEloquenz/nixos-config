{ config, lib, pkgs, ... }:
let
  inherit (lib.mine) sso;

  domain = "podcasts.eloque.nz";
  port = 3005;
  metricsPort = 9091;
in
{
  services.fleetTelemetry.scrape.rpodder = "127.0.0.1:${toString metricsPort}";

  sops.secrets.oidc-rpodder = sso.secret "rpodder";

  systemd.services.rpodder = {
    description = "rpodder podcast sync server";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    restartTriggers = [ config.sops.secrets.oidc-rpodder.sopsFile ];

    environment = {
      RPODDER_DATABASE_URL = "sqlite:///var/lib/rpodder/rpodder.db";
      RPODDER_HOST = "127.0.0.1";
      RPODDER_PORT = toString port;
      RPODDER_BASE_URL = "https://${domain}";
      RPODDER_REGISTRATION = "closed";
      RPODDER_PUBLIC_DIRECTORY = "false";
      RPODDER_OAUTH_ISSUER_URL = sso.issuer "rpodder";
      RPODDER_OAUTH_CLIENT_ID = "rpodder";
      RPODDER_OAUTH_PROVIDER_NAME = "OpenID";
      RPODDER_METRICS_ENABLED = "true";
      RPODDER_METRICS_HOST = "127.0.0.1";
      RPODDER_METRICS_PORT = toString metricsPort;
      RUST_LOG = "rpodder=info";
    };

    script = ''
      export RPODDER_OAUTH_CLIENT_SECRET="$(< "$CREDENTIALS_DIRECTORY/oidc-secret")"
      exec ${lib.getExe pkgs.rpodder} serve
    '';

    serviceConfig = {
      DynamicUser = true;
      StateDirectory = "rpodder";
      WorkingDirectory = "/var/lib/rpodder";
      LoadCredential = "oidc-secret:${config.sops.secrets.oidc-rpodder.path}";
      Restart = "on-failure";
      RestartSec = 5;

      CapabilityBoundingSet = "";
      NoNewPrivileges = true;
      PrivateDevices = true;
      ProtectClock = true;
      ProtectControlGroups = true;
      ProtectHome = true;
      ProtectHostname = true;
      ProtectKernelLogs = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      RestrictAddressFamilies = [ "AF_INET" "AF_INET6" "AF_UNIX" ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      SystemCallArchitectures = "native";
    };
  };
}
