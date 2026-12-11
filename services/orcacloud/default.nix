{ config, lib, pkgs, ... }:
let
  inherit (lib.mine) sso;

  domain = "orca.eloque.nz";
  port = 8686;
in
{
  sops.secrets.oidc-orcacloud = sso.secret "orcacloud";

  services.nginx.virtualHosts.${domain}.locations."/web/api/admin/".return = "403";

  systemd.services.localorcacloud = {
    description = "LocalOrcaCloud OrcaSlicer preset sync";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    restartTriggers = [ config.sops.secrets.oidc-orcacloud.sopsFile ];

    environment = {
      LOC_DATA = "/var/lib/localorcacloud";
      LOC_TLS = "off";
      LOC_PORT = toString port;
      LOC_CLIENT_IP_SOURCE = "RightmostXForwardedFor";
      LOC_PUBLIC_URL = "https://${domain}";
      LOC_OIDC_ISSUER = sso.issuer "orcacloud";
      LOC_OIDC_CLIENT_ID = "orcacloud";
      LOC_OIDC_CLIENT_SECRET_FILE = "%d/oidc-secret";
      LOC_OIDC_NAME = "Kanidm";
      LOC_PASSWORD_LOGIN = "off";
    };

    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.localorcacloud} serve";
      DynamicUser = true;
      StateDirectory = "localorcacloud";
      StateDirectoryMode = "0700";
      LoadCredential = "oidc-secret:${config.sops.secrets.oidc-orcacloud.path}";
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
