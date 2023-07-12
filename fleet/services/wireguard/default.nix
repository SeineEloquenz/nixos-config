{ pkgs
, ... }:
let

  user = "alexa";

  subnet = "10.100.0";

  interface = "enu1u1u1";
  port = 51820;

  ipt = "${pkgs.iptables}/bin/iptables";

  mkPeer = name: host: pubKey: { publicKey = pubKey; allowedIPs = [ "${subnet}.${toString host}/32" ]; };

in
{
  deployment.keys.wg-private = {
    name = "private";
    destDir = "/etc/wireguard";
    keyFile = "/home/${user}/.fleet/secrets/wireguard/private";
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
      (mkPeer "zen" 3 "Fdn3jWhvrJpb8ER8egV7BhlxXVk3ON22B+7jfc/zo2g=")
      (mkPeer "surface" 4 "LukmjXesZDR6YMcUHp1uiRfzFMuxXnXElaylImGoxEI=")
      (mkPeer "op8t" 5 "qjLD3aZKtlPOIHFMIhOI2bdqqeawoFpqJHVnBvPiHjc=")
      (mkPeer "genesis" 6 "Gv2J9mS6ofiLCcAz345PnesTqCqSnwsrzEg1A41rDB0=")
      (mkPeer "y7" 7 "j9DoTZm9VBxNtzUMhCW/h/428ADJcPa8Z+sZ7V0XeHg=")
    ];
  };
}
