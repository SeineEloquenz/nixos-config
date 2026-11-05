{ config, hostsInfo, ... }:
let
  inherit (hostsInfo) vpn;
in
{
  networking.networkmanager.unmanaged = [ "mcg" ];

  sops.secrets."mcg-vpn/${config.networking.hostName}" = {
    owner = "root";
    sopsFile = ../../../secrets/mcg-vpn.yml;
    format = "yaml";
  };

  networking.wireguard.interfaces."mcg" = {
    ips = [ "${vpn.ip config.networking.hostName}/24" ];
    privateKeyFile = "/run/secrets/mcg-vpn/${config.networking.hostName}";

    peers = [
      {
        publicKey = vpn.serverKey;
        allowedIPs = [ vpn.cidr hostsInfo.guestNet.cidr hostsInfo.lan.cidr ];
        inherit (vpn) endpoint;
        persistentKeepalive = 25;
        dynamicEndpointRefreshSeconds = 5;
      }
    ];
  };
  networking.resolvconf.extraConfig = ''
    name_servers='${hostsInfo.hosts.dns.targetHost}'
  '';
}
