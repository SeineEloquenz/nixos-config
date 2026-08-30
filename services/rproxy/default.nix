{ pkgs
, lib
, inputs
, ... }:
let
  inherit (lib.mine.proxy) mkProxy http;

  sniRoutes = lib.concatStringsSep "\n      " (lib.mapAttrsToList
    (domain: site: "${domain} ${lib.mine.hostIp site.host}:443;")
    lib.mine.sites);

  # a port carried in addition to 443 serves one site, so it needs no SNI lookup
  extraPortRoutes = lib.listToAttrs (lib.concatMap
    (site: map (port: lib.nameValuePair (toString port) (lib.mine.hostIp site.host))
      (site.extraPorts or []))
    (lib.attrValues lib.mine.sites));

  extraPortServers = lib.concatStringsSep "\n" (lib.mapAttrsToList (port: ip:
    "server {\n"
    + "        listen 0.0.0.0:${port};\n"
    + "        listen [::]:${port};\n"
    + "        proxy_protocol on;\n"
    + "        proxy_pass ${ip}:${port};\n"
    + "      }") extraPortRoutes);

  mkForward = site: {
    listen = [
      { addr = "0.0.0.0"; port = 80; }
      { addr = "[::]"; port = 80; }
    ];

    locations = {
      "^~ /.well-known/acme-challenge/".proxyPass = http (lib.mine.hostIp site.host);
      "/".return = "301 https://$host$request_uri";
    };
  };

  localHosts = lib.mapAttrs (_: vhost: vhost // { quic = false; }) {
    "seine.eloque.nz" = mkProxy {
      "/".root = inputs.homepage.packages.x86_64-linux.default;
    };

    "eloque.nz" = mkProxy {
      "/.well-known/matrix/server".return = "200 '{\"m.server\": \"matrix.eloque.nz\"}'";
      "/.well-known/matrix/client".return = "200 '{\"m.homeserver\": {\"base_url\": \"https://matrix.eloque.nz\"}}'";
      "/".return = "301 $scheme://seine.eloque.nz$request_uri";
    };
  };
in
{
  sops.secrets.claim-auth = {
    sopsFile = lib.mine.secretFile "rproxy/claim-auth";
    format = "binary";
    path = "/etc/claim-auth";
    owner = "nginx";
  };

  security.acme = {
    acceptTerms = true;
    defaults.email = "seine@eloque.nz";
#    defaults.server = "https://acme-staging-v02.api.letsencrypt.org/directory";
  };

  # 8443 stays off this list, it is the stream block's private handoff to the
  # http block and must not be reachable from outside
  networking.firewall.allowedTCPPorts =
    [ 80 443 ] ++ map lib.toInt (lib.attrNames extraPortRoutes);

  services.quits-web = {
    enable = true;
    package = inputs.quits-web;
    serverName = "app.quits.eloque.nz";
    enableACME = true;
  };

  services.nginx = {
    enable = true;

    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    defaultListen = [
      { addr = "0.0.0.0"; port = 80; ssl = false; }
      { addr = "[::]"; port = 80; ssl = false; }
      { addr = "127.0.0.1"; port = 8443; ssl = true; proxyProtocol = true; }
    ];

    commonHttpConfig = ''
      set_real_ip_from 127.0.0.1;
      real_ip_header proxy_protocol;
    '';

    virtualHosts = lib.mapAttrs (_: mkForward) lib.mine.sites // localHosts;

    streamConfig = ''
      log_format sni_access escape=json
        '{"sni":"$ssl_preread_server_name","port":$server_port,"upstream":"$upstream_addr",'
        '"remote_addr":"$remote_addr","status":"$status",'
        '"bytes_sent":$bytes_sent,"bytes_received":$bytes_received,'
        '"session_time":"$session_time"}';
      access_log syslog:server=unix:/dev/log,nohostname,tag=nginx_stream,severity=info sni_access;

      map $ssl_preread_server_name $backend {
        ${sniRoutes}
        default 127.0.0.1:8443;
      }

      server {
        listen 0.0.0.0:443;
        listen [::]:443;
        ssl_preread on;
        proxy_protocol on;
        proxy_pass $backend;
      }

      ${extraPortServers}
    '';
  };
}
