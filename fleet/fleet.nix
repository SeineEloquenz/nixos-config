{ lib, ... }:

rec {
  deployingUser = "alexa";
  internalDomain = "i.eloque.nz";
  hosts = {

    ## Foreign hosts
    bridge = {
      name = "bridge";
      targetHost = "192.168.178.60";
      sv = "foreign";
    };

    core = {
      name = "core";
      targetHost = "192.168.178.1";
      sv = "foreign";
    };

    fancontrol-0 = {
      name = "fancontrol-0";
      targetHost = "10.0.0.103";
      sv = "foreign";
    };

    hass = {
      name = "hass";
      targetHost = "192.168.178.31";
      sv = "foreign";
    };

    idrac-0 = {
      name = "idrac-0";
      targetHost = "192.168.178.61";
      sv = "foreign";
    };

    "rack-0.pve" = {
      name = "rack-0.pve";
      targetHost = "192.168.178.62";
      sv = "foreign";
    };

    ## Nix hosts

    cloud = {
      name = "cloud";
      services = [ (import ./services/nextcloud { rproxy = lib.fleet.hostIp "rproxy"; }) ];
      targetHost = "10.0.0.253";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    dns = let ip = "192.168.178.24"; in {
      name = "dns";
      services = [
        (import ./services/dns {
          inherit ip;
          domain = internalDomain;
          adBlock = true;
          routing = lib.mapAttrs (name: value: value.targetHost) hosts;
          allowedSubnets = [ "192.168.178" "10.100.0" ];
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
      targetHost = "10.0.0.251";
      sv = "23.05";
    };

    gitlab-runner = {
      name = "gitlab-runner";
      services = [ ./services/gitlab-runner ];
      targetHost = "10.0.0.248";
      tags = [ "infra" ];
      sv = "23.05";
    };

    grafana = {
      name = "grafana";
      services = [ (import ./services/grafana { domain = internalDomain; }) ];
      targetHost = "10.0.0.129";
      tags = [ "infra" ];
      sv = "23.05";
    };

    mail = {
      name = "mail";
      services = [
        (import ./services/turn { realm = "turn.mondcarion.group"; })
        (import ./services/mail {
          serverDomain = "mondcarion.group";
          mailDomains = [ "mondcarion.group" "eloque.nz" ];
          acmeEmail = "alexander.linder@mondcarion.group";
          accounts = {
            "alexander.linder@mondcarion.group" = {
              hashedPasswordFile = "/etc/mailserver/alexander.linder@mondcarion.group";
              aliases = [ "abuse@mondcarion.group" "postmaster@mondcarion.group" ];
            };
            "a.linder.spd@mondcarion.group".hashedPasswordFile = "/etc/mailserver/a.linder.spd@mondcarion.group";
            "seine@eloque.nz" = {
              hashedPasswordFile = "/etc/mailserver/seine@eloque.nz";
              aliases = [ "abuse@eloque.nz" "postmaster@eloque.nz" ];
            };
            "no-reply@mondcarion.group" = {
              hashedPasswordFile = "/etc/mailserver/no-reply@mondcarion.group";
              sendOnly = true;
            };
          };
          forwards = {
            "ops@mondcarion.group" = [ "alexander.linder@mondcarion.group" "me@cojo.sh" ];          
          };
        })
      ];
      targetHost = "89.58.52.13";
      tags = [ "public" "netcup" "stateful" ];
      hwProfile = ./profiles/netcupvm;
      sv = "23.05";
    };

    matrix = {
      name = "matrix";
      services = [ (import ./services/matrix { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.249";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    navidrome = {
      name = "navidrome";
      services = [ (import ./services/navidrome { homeserverUrl = "matrix.eloque.nz"; }) ];
      targetHost = "10.0.0.254";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    nix-cache = {
      name = "nix-cache";
      services = [ ./services/nix-cache ];
      targetHost = "10.0.0.250";
      tags = [ "infra" ];
      sv = "23.05";
    };

    rproxy = {
      name = "rproxy";
      services = [ ./services/rproxy ];
      targetHost = "10.0.0.128";
      tags = [ "infra" "public" ];
      sv = "23.05";
    };

    rustdesk = {
      name = "rustdesk";
      services = [ ];
      targetHost = "10.0.0.247";
      tags = [ "infra" "public" ];
      sv = "23.05";
    };

    vault = {
      name = "vault";
      services = [ (import ./services/vaultwarden { domain = "mondcarion.group"; }) ];
      targetHost = "10.0.0.252";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    wg = {
      name = "wg";
      services = [ (import ./services/wireguard { interface = "ens18"; port = 51820; subnet = "10.0.1"; }) ];
      targetHost = "10.0.0.130";
      tags = [ "public" "infra" ];
      sv = "23.05";
    };
  };
}
