{ lib
, inputs
, ... }:
{
  deployment.keys.spotdl = {
    name = "spotdl-auth";
    destDir = "/etc";
    user = "nginx";
    keyCommand = lib.fleet.mkKey "spotdl";
  };

  deployment.keys."claim-auth" = {
    name = "claim-auth";
    destDir = "/etc";
    user = "nginx";
    keyCommand = lib.fleet.mkKey "claim-auth";
  };

  security.acme = {
    acceptTerms = true;
    defaults.email = "seine@eloque.nz";
#    defaults.server = "https://acme-staging-v02.api.letsencrypt.org/directory";
  };

  networking.firewall.allowedTCPPorts = [ 80 443 8448 ];
  networking.firewall.allowedUDPPorts = [ 443 8448 ];

  services.nginx = {
    enable = true;

    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    clientMaxBodySize = "25G";

    virtualHosts = with lib.fleet.proxy; {
      # eloque.nz
      "audio.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "audio"}:8000";
          proxyWebsockets = true;
        };
      };

      "books.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "books"}:8083";
        };
      };

      "cloud.eloque.nz" = mkProxy {
        "/".proxyPass = httpWithReq (lib.fleet.hostIp "cloud");
        "/.well-known/carddav".return = redirect "remote.php/dav";
        "/.well-known/caldav".return = redirect "remote.php/dav";
        "/.well-known/webfinger".return = redirect "index.php/.well-known/webfinger";
        "/.well-known/nodeinfo".return = redirect "index.php/.well-known/nodeinfo";
      };

      "depot.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "depot"}:3333";
          proxyWebsockets = true;
        };
      };

      "docs.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "docs"}:8000";
          proxyWebsockets = true;
        };
      };

      "emberkeyd.eloque.nz" = mkProxy {
        "/".proxyPass = http "${lib.fleet.hostIp "emberkeyd"}:3030";
      };

      "claim.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "freeepic"}:80";
          basicAuthFile = "/etc/claim-auth";
        };
      };

      "justshop.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "justshop"}:80";
          proxyWebsockets = true;
        };
      };

      "matrix.eloque.nz" = mkProxy {
        "/".proxyPass = http "${lib.fleet.hostIp "matrix"}:8008";
      } // {
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
          { addr = "0.0.0.0"; port = 8448; ssl = true; }
          { addr = "[::]"; port = 8448; ssl = true; }
        ];
      };

      "music.eloque.nz" = mkProxy {
        "/".proxyPass = http "${lib.fleet.hostIp "navidrome"}:4533";
      };
      "dl.music.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "navidrome"}:8800";
          proxyWebsockets = true;
          basicAuthFile = "/etc/spotdl-auth";
        };
      };

      "photos.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "cloud"}:2283";
          proxyWebsockets = true;
        };
      };

      "recipes.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "recipes"}:8080";
          proxyWebsockets = true;
        };
        "/media/".proxyPass = http "${lib.fleet.hostIp "recipes"}";
      };

      "seine.eloque.nz" = mkProxy {
        "/".root = inputs.homepage.packages.x86_64-linux.default;
      };

      "syncv3.eloque.nz" = mkProxy { "/".proxyPass = http "${lib.fleet.hostIp "matrix"}:8009"; };

      "eloque.nz" = mkProxy {
        "/.well-known/matrix/server".return = "200 '{\"m.server\": \"matrix.eloque.nz\"}'";
        "/.well-known/matrix/client".return = "200 '{\"m.homeserver\": {\"base_url\": \"https://matrix.eloque.nz\"}, \"org.matrix.msc3575.proxy\": {\"url\": \"https://syncv3.eloque.nz\"}}'";
        "/".return = "301 $scheme://seine.eloque.nz$request_uri";
      };

      "vault.eloque.nz" = let vaultIp = lib.fleet.hostIp "vault"; in mkProxy {
        "/".proxyPass = http "${vaultIp}:8000";
        "/notifications/hub" = {
          proxyPass = http "${vaultIp}:3012";
          proxyWebsockets = true;
        };
        "/notifications/hub/negotiate".proxyPass = http "${vaultIp}:8000";
      };

      "videos.eloque.nz" = mkProxy {
        "/" = {
          proxyPass = http "${lib.fleet.hostIp "videos"}:8096";
          proxyWebsockets = true;
        };
      };
    };
  };
}
