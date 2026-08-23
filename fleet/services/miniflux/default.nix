{ lib, ... }:

{
  networking.firewall.allowedTCPPorts = [ 9999 ];

  sops.secrets.miniflux-env = {
    sopsFile = lib.fleet.secretFile "heap/miniflux-env";
    format = "binary";
    path = "/etc/miniflux.env";
  };

  services.miniflux = {
    enable = true;
    config.LISTEN_ADDR = "0.0.0.0:9999";
    adminCredentialsFile = "/etc/miniflux.env";
  };
}
