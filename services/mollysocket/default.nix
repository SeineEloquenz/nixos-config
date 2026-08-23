{ lib
, config
, pkgs
, ... }:

{

  services.nginx.virtualHosts."mollysocket.eloque.nz" = lib.fleet.proxy.mkProxy {
    "/" = {
      proxyPass = lib.fleet.proxy.http "localhost:8080";
      proxyWebsockets = true;
    };
  };

  sops.secrets.mollysocket-key = {
    sopsFile = lib.fleet.secretFile "mail/mollysocket-key";
    format = "binary";
    path = "/etc/mollysocket-key";
  };

  services.mollysocket = {
    enable = true;

    settings.port = 8080;

    settings.allowed_uuids = [ "11936e98-88cd-45f5-b286-c282ade6a882" ];
    settings.allowed_endpoints = [ "https://ntfy.sh" ];
   
    settings.vapid_key_file = "/run/credentials/mollysocket.service/mollysocket-key";
  };

  systemd.services.mollysocket.serviceConfig.LoadCredential = "mollysocket-key:/etc/mollysocket-key";
}
