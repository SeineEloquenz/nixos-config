{ lib
, ... }:
{
  security.acme = {
    acceptTerms = true;
    defaults.email = "alexander.linder@mondcarion.group";
#    defaults.server = "https://acme-staging-v02.api.letsencrypt.org/directory";
  };

  networking.firewall.allowedTCPPorts = [ 80 443 8448 ];

  services.nginx = {
    enable = true;

    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    clientMaxBodySize = "25G";

    commonHttpConfig = ''
      # Add HSTS header with preloading to HTTPS requests.
      # Adding this header to HTTP requests is discouraged
      map $scheme $hsts_header {
          https   "max-age=31536000; includeSubdomains; preload";
      }
      add_header Strict-Transport-Security $hsts_header;
    '';

    virtualHosts =
    let
      mkProxy = locations: {
        inherit locations;

        kTLS = true;
        forceSSL = true;
        enableACME = true;
      };

      proxy = target: "http://${target}";
      proxyWithReq = target: "http://${target}\$request_uri";
      redirect = target: "301 \$scheme://\$host/${target}";
    in {
      # mondcarion.group
      "cloud.mondcarion.group" = mkProxy {
        "/".proxyPass = proxyWithReq (lib.fleet.hostIp "cloud");
        "/.well-known/carddav".return = redirect "remote.php/dav";
        "/.well-known/caldav".return = redirect "remote.php/dav";
        "/.well-known/webfinger".return = redirect "index.php/.well-known/webfinger";
        "/.well-known/nodeinfo".return = redirect "index.php/.well-known/nodeinfo";
      };

      "matrix.mondcarion.group" = mkProxy {
        "/".proxyPass = proxy "${lib.fleet.hostIp "matrix-old"}:8008";
      } // {
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
          { addr = "0.0.0.0"; port = 8448; ssl = true; }
          { addr = "[::]"; port = 8448; ssl = true; }
        ];
      };

      "mondcarion.group" = mkProxy {
        "/.well-known/matrix/server".return = "200 '{\"m.server\": \"matrix.mondcarion.group\"}'";
        "/.well-known/matrix/client".return = "200 '{\"m.homeserver\": {\"base_url\": \"https://matrix.mondcarion.group\"}}'";
      };

      "navidrome.mondcarion.group" = mkProxy {
        "/".proxyPass = proxy "${lib.fleet.hostIp "navidrome"}:4533";
      };

      "pass.mondcarion.group" = let vaultIp = lib.fleet.hostIp "vault"; in mkProxy {
        "/".proxyPass = proxy "${vaultIp}:8000";
        "/notifications/hub" = {
          proxyPass = proxy "${vaultIp}:3012";
          proxyWebsockets = true;
        };
        "/notifications/hub/negotiate".proxyPass = proxy "${vaultIp}:8000";
      };

      # eloque.nz
      "matrix.eloque.nz" = mkProxy {
        "/".proxyPass = proxy "${lib.fleet.hostIp "matrix"}:8008";
      } // {
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
          { addr = "0.0.0.0"; port = 8448; ssl = true; }
          { addr = "[::]"; port = 8448; ssl = true; }
        ];
      };

      "eloque.nz" = mkProxy {
        "/.well-known/matrix/server".return = "200 '{\"m.server\": \"matrix.eloque.nz\"}'";
        "/.well-known/matrix/client".return = "200 '{\"m.homeserver\": {\"base_url\": \"https://matrix.eloque.nz\"}}'";
      };
    };
  };
}
