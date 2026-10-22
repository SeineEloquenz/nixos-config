{ interface
, port
, subnet }:

{ lib
, ... }:
let

  wg = "wg0";

  mkPeer = name: host: pubKey: { publicKey = pubKey; allowedIPs = [ "${subnet}.${toString host}/32" ]; };

in
{
  sops.secrets.wg-private = {
    sopsFile = lib.mine.secretFile "dns/wireguard-private";
    format = "binary";
    path = "/etc/wireguard/private";
  };

  networking.nat.enable = true;
  networking.nat.externalInterface = interface;
  networking.nat.internalInterfaces = [ wg ];
  networking.firewall.allowedUDPPorts = [ port ];

  networking.wireguard.interfaces.${wg} = {
    ips = [ "${subnet}.1/24" ];

    listenPort = port;

    privateKeyFile = "/etc/wireguard/private";

    peers = [
      (mkPeer "pres" 2 "dcibHPcaQeICuZPVzCSAdSMWFfhMu0Bm4l5jpfx6iGM=")
      (mkPeer "op8t" 5 "qjLD3aZKtlPOIHFMIhOI2bdqqeawoFpqJHVnBvPiHjc=")
      (mkPeer "y7" 7 "j9DoTZm9VBxNtzUMhCW/h/428ADJcPa8Z+sZ7V0XeHg=")
      (mkPeer "pbs" 8 "mYFxrfw6OjL3imczKtbEAqjmZ8dqH5KT1y+45PYXdz8=")
    ];
  };
}
