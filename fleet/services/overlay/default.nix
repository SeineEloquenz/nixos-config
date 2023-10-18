{ server
, port
, subnet }:

{ pkgs
, config
, lib
, ... }:
let

  myId = lib.fleet.toID config.networking.hostName;

  serverPeer = {
    publicKey = lib.readFile ../../secrets/overlay/${server.name}.pub;
    allowedIPs = [ "${subnet}.0/24" ];
    endpoint = "${server.fqdn}:${toString port}";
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

    listenPort = port;

    privateKeyFile = "/etc/wireguard/overlay";

    peers = if config.networking.hostName == server.name then peers else [ serverPeer ];
  };
}
