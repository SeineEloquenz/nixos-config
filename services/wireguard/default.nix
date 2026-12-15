{ interface }:

{ config
, lib
, hostsInfo
, ... }:
let

  wg = "wg0";

  inherit (hostsInfo) vpn;

  pskSecret = name: "wg-psk/${name}";

in
{
  sops.secrets = {
    wg-private = {
      sopsFile = lib.mine.secretFile "dns/wireguard-private";
      format = "binary";
      path = "/etc/wireguard/private";
    };
  } // lib.genAttrs (map pskSecret (lib.attrNames vpn.peers)) (_: {
    sopsFile = lib.mine.secretFile vpn.pskFile;
  });

  networking.nat.enable = true;
  networking.nat.externalInterface = interface;
  networking.nat.internalInterfaces = [ wg ];
  networking.firewall.allowedUDPPorts = [ vpn.port ];

  networking.wireguard.interfaces.${wg} = {
    ips = [ "${vpn.prefix}.1/24" ];

    listenPort = vpn.port;

    privateKeyFile = "/etc/wireguard/private";

    peers = map (name: {
      inherit (vpn.peers.${name}) publicKey;
      presharedKeyFile = config.sops.secrets.${pskSecret name}.path;
      allowedIPs = [ "${vpn.ip name}/32" ];
    }) (lib.sort (a: b: vpn.peers.${a}.id < vpn.peers.${b}.id) (lib.attrNames vpn.peers));
  };
}
