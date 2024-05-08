{ lib
, ... }:

{
  networking.firewall.allowedTCPPorts = [ 80 ];

  deployment.keys."justshop" = {
    name = "justshop";
    destDir = "/etc";
    user = "nginx";
    keyFile = lib.fleet.mkKeyFile "justshop";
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
