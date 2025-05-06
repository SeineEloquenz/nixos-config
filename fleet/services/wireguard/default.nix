{ interface
, port
, subnet }:

{ pkgs
, lib
, ... }:
let

  ipt = "${pkgs.iptables}/bin/iptables";

  mkPeer = name: host: pubKey: { publicKey = pubKey; allowedIPs = [ "${subnet}.${toString host}/32" ]; };

in
{
  deployment.keys.wg-private = {
    name = "private";
    destDir = "/etc/wireguard";
    keyCommand = lib.fleet.mkKey "wireguard/private";
  };

  networking.nat.enable = true;
  networking.nat.externalInterface = interface;
  networking.nat.internalInterfaces = [ "wg0" ];
  networking.firewall.allowedUDPPorts = [ port ];

  networking.wireguard.interfaces.wg0 = {
    ips = [ "${subnet}.1/24" ];

    listenPort = port;

    postSetup = ''
      ${ipt} -A FORWARD -i %i -j ACCEPT;${ipt} -A FORWARD -o %i -j ACCEPT; ${ipt} -t nat -A POSTROUTING -o ${interface} -j MASQUERADE
    '';

    postShutdown = ''
      ${ipt} -D FORWARD -i %i -j ACCEPT;${ipt} -D FORWARD -o %i -j ACCEPT; ${ipt} -t nat -D POSTROUTING -o ${interface} -j MASQUERADE
    '';

    privateKeyFile = "/etc/wireguard/private";

    peers = [
      (mkPeer "pres" 2 "dcibHPcaQeICuZPVzCSAdSMWFfhMu0Bm4l5jpfx6iGM=")
      (mkPeer "op8t" 5 "qjLD3aZKtlPOIHFMIhOI2bdqqeawoFpqJHVnBvPiHjc=")
      (mkPeer "y7" 7 "j9DoTZm9VBxNtzUMhCW/h/428ADJcPa8Z+sZ7V0XeHg=")
      (mkPeer "pbs" 8 "mYFxrfw6OjL3imczKtbEAqjmZ8dqH5KT1y+45PYXdz8=")
      (mkPeer "legion" 9 "gjMrsksOSa+dQlXEZaKCcKiO+Q9x/NeRJY//9KxSil4=")
    ];
  };
}
