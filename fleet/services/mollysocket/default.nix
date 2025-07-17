{ lib, ... }:

#####
# Uncomment commented lines for setup
#####

#let
#  port = 8080;
#in
{

#  networking.firewall.allowedTCPPorts = [ port ];

  deployment.keys.mollysocket-env = {
    name = "mollysocket.env";
    destDir = "/etc";
    keyCommand = lib.fleet.mkKey "mollysocket.env";
  };

  services.mollysocket = {
    enable = true;

#    settings.port = port;
#    settings.host = "0.0.0.0";
    settings.webserver = false;
   
    environmentFile = "/etc/mollysocket.env";
  };
}
