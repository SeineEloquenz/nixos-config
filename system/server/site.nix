{ config, lib, ... }:
let
  mine = lib.filterAttrs (_: site: site.host == config.networking.hostName) lib.mine.sites;

  tlsPorts = site: [ 443 ] ++ (site.extraPorts or []);

  mkListen = site:
    [ { addr = "0.0.0.0"; port = 80; } { addr = "[::]"; port = 80; } ]
    ++ lib.concatMap (port: [
         { addr = "0.0.0.0"; inherit port; ssl = true; proxyProtocol = true; }
         { addr = "[::]"; inherit port; ssl = true; proxyProtocol = true; }
       ]) (tlsPorts site)
    # expose a non-proxy tls host on localhost
    ++ [ { addr = "127.0.0.1"; port = 443; ssl = true; } ];

  mkVhost = site: {
    listen = mkListen site;
    forceSSL = true;
    enableACME = true;
    kTLS = true;
  } // lib.optionalAttrs (site ? port) {
    extraConfig = ''
      client_max_body_size 25G;
      proxy_buffering off;
      add_header Strict-Transport-Security "max-age=31536000; includeSubdomains";
    '';

    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString site.port}";
      proxyWebsockets = true;
    };
  };
in
lib.mkIf (mine != {}) {
  services.nginx = {
    enable = true;

    virtualHosts = lib.mapAttrs (_: mkVhost) mine;

    # without this every request is attributed to rproxy in the access log and in
    # anything built on remote_addr
    commonHttpConfig = ''
      set_real_ip_from ${lib.mine.hostIp "rproxy"};
      real_ip_header proxy_protocol;
    '';
  };

  # a portless site relies on another module owning the vhost. Without one it gets a
  # valid cert, no locations and a bare 403 that shows up in no log.
  assertions = lib.mapAttrsToList (domain: site: {
    assertion = site ? port || config.services.nginx.virtualHosts.${domain}.locations != { };
    message = "site ${domain} has no port and no module defining locations on its vhost";
  }) mine;

  # resolve our own names locally so the loopback listener is reached under a
  # name the certificate actually covers
  networking.hosts."127.0.0.1" = lib.attrNames mine;

  networking.firewall.allowedTCPPorts =
    [ 80 ] ++ lib.concatMap tlsPorts (lib.attrValues mine);

  security.acme = {
    acceptTerms = true;
    defaults.email = "seine@eloque.nz";
  };
}
