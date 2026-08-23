{ lib
, ... }:

{
  networking.firewall.allowedTCPPorts = [ 80 ];

  sops.secrets.justshop = {
    sopsFile = lib.fleet.secretFile "heap/justshop";
    format = "binary";
    path = "/etc/justshop";
    owner = "nginx";
  };

  services.justshop.enable = true;

  services.nginx = {
    enable = true;

    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;

    clientMaxBodySize = "50M";

    virtualHosts.justshop = {
      default = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:3030";
        proxyWebsockets = true;

        basicAuthFile = "/etc/justshop";
      };

      quic = true;
    };
  };
}
