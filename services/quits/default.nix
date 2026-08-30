{ lib, ... }:

{
  sops.secrets.quits-env = {
    sopsFile = lib.mine.secretFile "heap/quits-env";
    format = "binary";
    path = "/etc/quits-server.env";
  };

  services.quits-server = {
    enable = true;
    port = 8080;
    behindProxy = true;
    environmentFile = "/etc/quits-server.env";

    extraEnvironment = {
      QUITS_MAX_GROUPS = "100";
    };
  };
}
