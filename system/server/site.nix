{ config, lib, hostsInfo, ... }:
let
  mine = lib.filterAttrs (_: site: site.host == config.networking.hostName) hostsInfo.sites;

  isInternal = site: site ? allowFrom;

  tlsPorts = site: [ 443 ] ++ (site.extraPorts or []);

  proxiedListen = site:
    lib.concatMap (port: [
      { addr = "0.0.0.0"; inherit port; ssl = true; proxyProtocol = true; }
      { addr = "[::]"; inherit port; ssl = true; proxyProtocol = true; }
    ]) (tlsPorts site)
    # expose a non-proxy tls host on localhost
    ++ [ { addr = "127.0.0.1"; port = 443; ssl = true; } ];

  # rproxy does not route internal sites, so clients connect without proxy_protocol
  directListen = [
    { addr = "0.0.0.0"; port = 443; ssl = true; }
    { addr = "[::]"; port = 443; ssl = true; }
  ];

  accessRules = site:
    lib.concatMapStrings (addr: "allow ${addr};\n") site.allowFrom + "deny all;";

  mkVhost = site: {
    listen = if isInternal site then directListen else proxiedListen site;
  } // lib.optionalAttrs (site ? port) {
    extraConfig = ''
      client_max_body_size 25G;
      proxy_buffering off;
    '';

    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString site.port}";
      proxyWebsockets = true;
      extraConfig = lib.optionalString (isInternal site) (accessRules site);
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
  }) mine
  # access rules only exist on the generated proxy location
  ++ lib.mapAttrsToList (domain: site: {
    assertion = !(isInternal site) || site ? port;
    message = "internal site ${domain} needs a port, otherwise allowFrom is not enforced";
  }) mine;

  # resolve our own names locally so the loopback listener is reached under a
  # name the certificate actually covers
  networking.hosts."127.0.0.1" = lib.attrNames mine;

  networking.firewall.allowedTCPPorts = lib.concatMap tlsPorts (lib.attrValues mine);
}
