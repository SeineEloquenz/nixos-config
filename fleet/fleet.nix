{ lib, ... }:
let
  mkForeign = ip: {
    targetHost = ip;
    sv = "foreign";
  };
in
rec {
  deployingUser = "alexa";
  fleetDir = "/home/${deployingUser}/.fleet";
  internalDomain = "i.eloque.nz";

  privSubnet = "10.1.0";

  hosts = lib.mapAttrs (name: value: (value // { inherit name; })) {

    ## Foreign hosts
    core-0 = mkForeign "192.168.100.1";
    core-1 = mkForeign "192.168.101.1";
    fancontrol-0 = mkForeign "10.0.0.103";
    pbs = mkForeign "10.100.0.8";
    idrac-0 = mkForeign "192.168.100.130";
    "rack-0.pve" = mkForeign "192.168.100.131";

    ## Nix hosts

    cloud = {
      services = [
        (import ./services/immich {} )
        (import ./services/nextcloud { 
          rproxy = lib.fleet.hostIp "rproxy";
          domain = "eloque.nz";
          extraDomains = [ "cloud.mondcarion.group" ];
          mailDomain = "eloque.nz";
        })
      ];
      targetHost = "10.0.0.253";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    dns = let ip = "192.168.100.132"; in {
      services = [
        (import ./services/dns {
          inherit ip;
          domain = internalDomain;
          adBlock = true;
          routing = lib.mapAttrs (name: value: value.targetHost) hosts;
          allowedSubnets = [ "192.168.100" "10.100.0" ];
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

    docs = {
      additionalSpace = "8192M";
      services = [ (import ./services/paperless { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.250";
      sv = "23.11";
    };

    freeepic = {
      additionalSpace = "6144M";
      services = [ ./services/freeepic ];
      targetHost = "10.0.0.251";
      sv = "23.05";
    };

    grafana = {
      services = [ (import ./services/grafana { domain = internalDomain; }) ];
      targetHost = "10.0.0.129";
      tags = [ "infra" ];
      sv = "23.05";
    };

    justshop = {
      services = [ ./services/justshop ];
      targetHost = "10.0.0.246";
      tags = [ "public" "stateful" ];
      sv = "23.11";
    };

    mail = {
      services = [
        ./services/aimless-onions
        (import ./services/turn { realm = "turn.eloque.nz"; })
        (import ./services/mail {
          serverDomain = "eloque.nz";
          mailDomains = [ "mondcarion.group" "eloque.nz" "a-linder.de" ];
          acmeEmail = "seine@eloque.nz";
          accounts = {
            "alexander.linder@mondcarion.group" = {
              hashedPasswordFile = "/etc/mailserver/alexander.linder@mondcarion.group";
              aliases = [ "@mondcarion.group" ];
            };
            "me@a-linder.de" = {
              hashedPasswordFile = "/etc/mailserver/me@a-linder.de";
              aliases = [ "@a-linder.de" ];
            };
            "seine@eloque.nz" = {
              hashedPasswordFile = "/etc/mailserver/seine@eloque.nz";
              aliases = [ "abuse@eloque.nz" "postmaster@eloque.nz" ];
            };
            "no-reply@mondcarion.group" = {
              hashedPasswordFile = "/etc/mailserver/no-reply@mondcarion.group";
              sendOnly = true;
            };
            "no-reply@eloque.nz" = {
              hashedPasswordFile = "/etc/mailserver/no-reply@eloque.nz";
              sendOnly = true;
            };
          };
          forwards = {
            "kaffee@eloque.nz" = [ "seine@eloque.nz" "yasmin.l.schweiger@gmail.com" ];
            "ops@mondcarion.group" = [ "alexander.linder@mondcarion.group" "me@cojo.sh" ];          
          };
        })
      ];
      targetHost = "89.58.52.13";
      tags = [ "public" "netcup" "stateful" ];
      hwProfile = ./profiles/netcupvm;
      sv = "23.05";
    };

    mail-backup = {
      additionalSpace = "8192M";
      services = [ (import ./services/mailBackup { mailDomain = "mail.eloque.nz"; }) ];
      targetHost = "10.0.0.247";
      tags = [ "infra" "stateful" ];
      sv = "23.11";
    };

    matrix = {
      services = [ (import ./services/matrix { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.249";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    navidrome = {
      services = [ (import ./services/navidrome { homeserverUrl = "matrix.eloque.nz"; }) ];
      targetHost = "10.0.0.254";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    rproxy = {
      services = [ ./services/rproxy ];
      targetHost = "10.0.0.128";
      tags = [ "infra" "public" ];
      sv = "23.05";
    };

    thesis-runner = {
      additionalSpace = "50G";
      services = [{ programs.tmux.enable = true; }];
      targetHost = "10.0.0.245";
      tags = [ "stateful" ];
      sv = "24.05";
    };

    vault = {
      services = [ (import ./services/vaultwarden { domain = "eloque.nz"; mailHost = "eloque.nz"; }) ];
      targetHost = "10.0.0.252";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    wg = {
      services = [ ];
      targetHost = "10.0.0.130";
      tags = [ "public" "infra" ];
      sv = "23.05";
    };
  };
}
