{ lib, ... }:

{
  services.fleetTelemetry.scrape.miniflux = "127.0.0.1:9999";

  networking.firewall.allowedTCPPorts = [ 9999 ];

  sops.secrets.miniflux-env = {
    sopsFile = lib.mine.secretFile "heap/miniflux-env";
    format = "binary";
    path = "/etc/miniflux.env";
  };

  services.miniflux = {
    enable = true;
    config = {
      LISTEN_ADDR = "0.0.0.0:9999";
      METRICS_COLLECTOR = "1";
      METRICS_ALLOWED_NETWORKS = "127.0.0.1/32";
    };
    adminCredentialsFile = "/etc/miniflux.env";
  };
}
