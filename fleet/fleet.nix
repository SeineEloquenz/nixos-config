{ lib, ... }:
{
  deployingUser = "alexa";
  hosts = {
    cloud = {
      name = "cloud";
      services = [ (import ./services/nextcloud { rproxy = lib.fleet.hostIp "rproxy"; }) ];
      targetHost = "192.168.178.253";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    dns = let ip = "192.168.178.24"; in {
      name = "dns";
      services = [
        (import ./services/dns {
          ip = ip;
          domain = "internal.mondcarion.group";
          subnet = "192.168.178";
          routing = {
            bridge = 59;
            cloud = 253;
            core = 1;
            dns = 24;
            fancontrol-0 = 103;
            freeepic = 251;
            grafana = 129;
            ha = 31;
            idrac-0 = 61;
            matrix = 124;
            navidrome = 254;
            nix-cache = 250;
            pc = 20;
            "rack-0.pve" = 62;
            switch = 60;
            vault = 252;
            zenbook = 21;
          };
          allowedSubnets = [ "10.100.0" ];
        })
        ./services/dyndns
        (import ./services/wireguard { interface = "enu1u1u1"; port = 51820; subnet = "10.100.0"; })
      ];
      targetHost = ip;
      tags = [ "infra" ];
      system = "aarch64-linux";
      hwProfile = ./profiles/raspi3b;
      sv = "23.05";
    };

    freeepic = {
      name = "freeepic";
      services = [ ./services/freeepic ];
      targetHost = "192.168.178.251";
      sv = "23.05";
    };

    grafana = {
      name = "grafana";
      services = [ ./services/grafana ];
      targetHost = "192.168.178.129";
      tags = [ "infra" ];
      sv = "23.05";
    };

    hass = {
      name = "hass";
      targetHost = "192.168.178.31";
      sv = "foreign";
    };

    matrix = {
      name = "matrix";
      services = [ ./services/matrix ];
      targetHost = "192.168.178.249";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    matrix-old = {
      name = "matrix-old";
      targetHost = "192.168.178.124";
      sv = "foreign";
    };

    navidrome = {
      name = "navidrome";
      services = [ ./services/navidrome ];
      targetHost = "192.168.178.254";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    nix-cache = {
      name = "nix-cache";
      services = [ ./services/nix-cache ];
      targetHost = "192.168.178.250";
      tags = [ "infra" ];
      sv = "23.05";
    };

    rproxy = {
      name = "rproxy";
      services = [ ./services/rproxy ];
      targetHost = "192.168.178.128";
      tags = [ "infra" "public" ];
      sv = "23.05";
    };

    vault = {
      name = "vault";
      services = [ ./services/vaultwarden ];
      targetHost = "192.168.178.252";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    wg = {
      name = "wg";
      services = [ (import ./services/wireguard { interface = "ens18"; port = 51820; subnet = "10.0.1"; }) ];
      targetHost = "192.168.178.130";
      tags = [ "public" "infra" ];
      sv = "23.05";
    };
  };
}
