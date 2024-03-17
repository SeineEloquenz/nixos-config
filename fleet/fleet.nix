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
    bridge = mkForeign "192.168.178.60";
    core = mkForeign "192.168.178.1";
    fancontrol-0 = mkForeign "10.0.0.103";
    hass = mkForeign "192.168.178.31";
    idrac-0 = mkForeign "192.168.178.61";
    "rack-0.pve" = mkForeign "192.168.178.62";

    ## Nix hosts

    cloud = {
      services = [ (import ./services/nextcloud { rproxy = lib.fleet.hostIp "rproxy"; }) ];
      targetHost = "10.0.0.253";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    dns = let ip = "192.168.178.24"; in {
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
      services = [ ./services/freeepic ];
      targetHost = "10.0.0.251";
      sv = "23.05";
    };

    gitlab-runner = {
      services = [ ./services/gitlab-runner ];
      targetHost = "10.0.0.248";
      tags = [ "infra" ];
      sv = "23.05";
    };

    grocy = {
      services = [ (import ./services/grocy { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.250";
      tags = [ "public" "stateful" ];
      sv = "23.11";
    };

    grafana = {
      services = [ (import ./services/grafana { domain = internalDomain; }) ];
      targetHost = "10.0.0.129";
      tags = [ "infra" ];
      sv = "23.05";
    };

    mail = {
      services = [
        (import ./services/turn { realm = "turn.mondcarion.group"; })
        (import ./services/mail {
          serverDomain = "mondcarion.group";
          mailDomains = [ "mondcarion.group" "eloque.nz" "a-linder.de" ];
          acmeEmail = "alexander.linder@mondcarion.group";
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
            "kaffee@eloque.nz".hashedPasswordFile = "/etc/mailserver/kaffee@eloque.nz";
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

    vault = {
      services = [ (import ./services/vaultwarden { domain = "eloque.nz"; mailHost = "mondcarion.group"; }) ];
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
