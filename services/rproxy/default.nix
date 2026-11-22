{ pkgs
, lib
, inputs
, hostsInfo
, ... }:
let
  sniRoutes = lib.concatStringsSep "\n      " (lib.mapAttrsToList
    (domain: site: "${domain} ${lib.mine.hostIp site.host}:443;")
    (lib.filterAttrs (_: site: !(site ? allowFrom)) hostsInfo.sites));

  # a port carried in addition to 443 serves one site, so it needs no SNI lookup
  extraPortRoutes = lib.listToAttrs (lib.concatMap
    (site: map (port: lib.nameValuePair (toString port) (lib.mine.hostIp site.host))
      (site.extraPorts or []))
    (lib.attrValues hostsInfo.sites));

  extraPortServers = lib.concatStringsSep "\n" (lib.mapAttrsToList (port: ip:
    "server {\n"
    + "        listen 0.0.0.0:${port};\n"
    + "        listen [::]:${port};\n"
    + "        proxy_protocol on;\n"
    + "        proxy_pass ${ip}:${port};\n"
    + "      }") extraPortRoutes);
in
{
  sops.secrets.claim-auth = {
    sopsFile = lib.mine.secretFile "rproxy/claim-auth";
    format = "binary";
    path = "/etc/claim-auth";
    owner = "nginx";
  };

  networking.mesh.needs = lib.mkMerge (lib.mapAttrsToList (_: site: {
    ${site.host} = lib.optional (!(site ? allowFrom)) 443 ++ (site.extraPorts or [ ]);
  }) hostsInfo.sites);

  # 8443 stays off this list, it is the stream block's private handoff to the
  # http block and must not be reachable from outside
  networking.firewall.allowedTCPPorts =
    [ 443 ] ++ map lib.toInt (lib.attrNames extraPortRoutes);

  services.quits-web = {
    enable = true;
    package = inputs.quits-web;
    serverName = "app.quits.eloque.nz";
  };

  services.nginx = {
    enable = true;

    # proxyProtocol = true would trip the nixpkgs check that enableACME has an
    # HTTP-01 listener, which does not apply to DNS-01
    defaultListen = [
      { addr = "127.0.0.1"; port = 8443; ssl = true; extraParameters = [ "proxy_protocol" ]; }
    ];

    commonHttpConfig = ''
      set_real_ip_from 127.0.0.1;
      real_ip_header proxy_protocol;
    '';

    virtualHosts = {
      "seine.eloque.nz".locations."/".root = inputs.homepage.packages.${pkgs.stdenv.hostPlatform.system}.default;

      "eloque.nz".locations = {
        "/.well-known/matrix/server".return = "200 '{\"m.server\": \"matrix.eloque.nz\"}'";
        "/.well-known/matrix/client".return = "200 '{\"m.homeserver\": {\"base_url\": \"https://matrix.eloque.nz\"}}'";
        "/".return = "301 https://seine.eloque.nz$request_uri";
      };
    };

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
