{ lib, ... }:

{
  sops.secrets.quits-env = {
    sopsFile = lib.fleet.secretFile "heap/quits-env";
    format = "binary";
    path = "/etc/quits-server.env";
  };

  services.quits-server = {
    enable = true;
    host = "0.0.0.0";        # default 127.0.0.1
    port = 8080;
    openFirewall = true;
    behindProxy = true;
    environmentFile = "/etc/quits-server.env";

    extraEnvironment = {
      QUITS_MAX_GROUPS = "100";
    };
  };
}
