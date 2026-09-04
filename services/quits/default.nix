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
    metrics.enable = true;

    extraEnvironment = {
      QUITS_MAX_GROUPS = "10000";
    };
  };

  services.fleetTelemetry.scrape.quits = "127.0.0.1:9109";
}
