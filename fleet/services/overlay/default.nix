{ server
, port
, subnet }:

{ pkgs
, config
, lib
, ... }:
let
  sysctl = "${pkgs.procps}/bin/sysctl";

  myId = lib.fleet.toID config.networking.hostName;
  isServer = config.networking.hostName == server.name;

  serverPeer = {
    publicKey = lib.readFile ../../secrets/overlay/${server.name}.pub;
    allowedIPs = [ "${subnet}.0/24" ];
    endpoint = "${server.fqdn}:${toString port}";
    dynamicEndpointRefreshSeconds = 30;
    persistentKeepalive = 30;
  };
  mkPeer = name: host: { publicKey = lib.readFile ../../secrets/overlay/${name}.pub; allowedIPs = [ "${subnet}.${toString host}/32" ]; };

  peers = map (host: mkPeer host.name (lib.fleet.toID host.name)) (lib.filter (host: config.networking.hostName != host.name) lib.fleet.nixHosts);
in
{
  deployment.keys.overlay-private = {
    name = "overlay";
    destDir = "/etc/wireguard";
    keyFile = lib.fleet.mkKeyFile "overlay/${config.networking.hostName}.priv";
  };

  networking.firewall.allowedUDPPorts = [ port ];

  networking.wireguard.interfaces.wgMCG = {
    ips = [ "${subnet}.${toString myId}/24" ];

    listenPort = if isServer then port else null;

    postSetup = if isServer then "${sysctl} -w net.ipv4.ip_forward=1" else "";
    postShutdown = if isServer then "${sysctl} -w net.ipv4.ip_forward=0" else "";

    privateKeyFile = "/etc/wireguard/overlay";

    peers = if isServer then peers else [ serverPeer ];
  };
}
