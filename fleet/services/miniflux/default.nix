{ lib, ... }:

{
  networking.firewall.allowedTCPPorts = [ 9999 ];

  deployment.keys."miniflux-env" = {
    name = "miniflux.env";
    destDir = "/etc";
    user = "miniflux";
    keyCommand = lib.fleet.mkKey "miniflux-env";
  };

  services.miniflux = {
    enable = true;
    config.LISTEN_ADDR = "0.0.0.0:9999";
    adminCredentialsFile = "/etc/miniflux.env";
  };
}
