{ config, pkgs, ... }:
let
  id = if config.networking.hostName == "mcgpres" then 2 else 7;
  ips = [ "10.100.0.${toString id}/24" ];
  vpnDns = "192.168.100.132";
  vpnSubnet = "192.168.100.0/24";
in
{
  environment.etc."ssl/certs/kit-v4-ca.pem".source = ./kit-v4-ca.pem;

  networking.networkmanager.unmanaged = [ "mcg" ];

  sops.secrets."mcg-vpn/${config.networking.hostName}" = {
    owner = "root";
    sopsFile = ./../../secrets/mcg-vpn.yml;
    format = "yaml";
  };  

  networking.wireguard.interfaces."mcg" = {
    inherit ips;
    privateKeyFile = "/run/secrets/mcg-vpn/${config.networking.hostName}";

    peers = [
      {
        publicKey = "bPmzguRkP08IsdOY36CQVVnSAoZ9I3E7rr9TRs/oDzU=";
        allowedIPs = [ "10.100.0.0/24" "10.0.0.0/24" vpnSubnet ];
        endpoint = "eloque.nz:51820";
        persistentKeepalive = 25;
        dynamicEndpointRefreshSeconds = 5;
      }
    ];
  };
  networking.resolvconf.extraConfig = ''
    name_servers='${vpnDns}'
  '';
}
