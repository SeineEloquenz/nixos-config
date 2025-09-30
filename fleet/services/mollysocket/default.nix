{ lib
, config
, pkgs
, ... }:

#####
# Uncomment commented lines for setup
#####

#let
#  port = 8080;
#in
{

#  networking.firewall.allowedTCPPorts = [ port ];

  deployment.keys.mollysocket-key = {
    name = "mollysocket-key";
    destDir = "/etc";
    keyCommand = lib.fleet.mkKey "mollysocket-key";
  };

  services.mollysocket = {
    enable = true;

#    settings.port = port;
#    settings.host = "0.0.0.0";
    settings.webserver = false;

    settings.allowed_uuids = [ "11936e98-88cd-45f5-b286-c282ade6a882" ];
    settings.allowed_endpoints = [ "https://ntfy.sh" ];
   
    settings.vapid_key_file = "/run/credentials/mollysocket.service/mollysocket-key";
  };

  systemd.services.mollysocket.serviceConfig.LoadCredential = "mollysocket-key:/etc/mollysocket-key";
}
