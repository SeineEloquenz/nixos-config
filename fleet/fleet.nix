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
  secretDb = "${fleetDir}/secrets.kdbx";
  keyPath = "/home/${deployingUser}/.config/fleet";

  internalDomain = "i.eloque.nz";

  privSubnet = "10.1.0";

  subnetCaches = {
    "10.0.0.0" = "http://10.0.0.129:8501";
    "192.168.100.0" = "http://10.0.0.129:8501";
  };

  routing = lib.mapAttrs' (name: value: { name = value.targetHost; value = [ "${name}.${internalDomain}" ]; }) hosts;

  hosts = lib.mapAttrs (name: value: (value // { inherit name; })) {

    ## Foreign hosts
    core-0 = mkForeign "192.168.100.1";
    core-1 = mkForeign "192.168.101.1";
    ha = mkForeign "192.168.101.129";
    fancontrol-0 = mkForeign "10.0.0.103";
    pbs = mkForeign "10.100.0.8";
    idrac-0 = mkForeign "192.168.100.130";
    "rack-0.pve" = mkForeign "192.168.100.131";

    ## Nix hosts
    audio = {
      additionalSpace = "32G";
      services = [ ./services/audiobookshelf ];
      targetHost = "10.0.0.243";
      tags = [ "public" "stateful"];
      sv = "24.05";
    };

    books = {
      additionalSpace = "16G";
      services = [ ./services/calibre ];
      targetHost = "10.0.0.239";
      tags = [ "public" "stateful" ];
      sv = "24.11";
    };

    cache = {
      additionalSpace = "64G";
      services = [ (import ./services/cache { dns = lib.fleet.hostIp "dns"; }) ];
      targetHost = "10.0.0.129";
      tags = [ "infra" ];
      sv = "24.05";
    };

    cloud = {
      services = [
        (import ./services/immich {} )
        (import ./services/nextcloud { 
          rproxy = lib.fleet.hostIp "rproxy";
          domain = "eloque.nz";
          mailDomain = "eloque.nz";
        })
      ];
      targetHost = "10.0.0.253";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    depot = {
      services = [ ./services/ghostfolio ];
      targetHost = "10.0.0.240";
      tags = [ "public" "stateful" ];
      sv = "24.11";
    };

    dns = let ip = "192.168.100.132"; in {
      services = [
        (import ./services/dns {
          inherit ip;
          domain = internalDomain;
          adBlock = true;
          routing = lib.mapAttrs (name: value: value.targetHost) hosts;
          allowedSubnets = [ "192.168.100" "10.0.0" "10.100.0" ];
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

    dyndns-0 = {
      services = [ ./services/dyndns ];
      targetHost = "10.0.0.130";
      tags = [ "infra" ];
      sv = "24.05";
    };

    docs = {
      additionalSpace = "8192M";
      services = [ (import ./services/paperless { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.250";
      sv = "23.11";
    };

    docker = {
      services = [ ./services/docker ];
      targetHost = "10.0.0.241";
      tags = [ "stateful" ];
      sv = "24.11";
    };

    emberkeyd = {
      services = [ ./services/emberkeyd ];
      targetHost = "10.0.0.245";
      sv = "24.05";
    };

    freeepic = {
      additionalSpace = "6144M";
      services = [ ./services/freeepic ];
      targetHost = "10.0.0.251";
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
        (import ./services/mail {
          serverDomain = "eloque.nz";
          mailDomains = [ "eloque.nz" "a-linder.de" ];
          acmeEmail = "seine@eloque.nz";
          accounts = {
            "me@a-linder.de" = {
              hashedPasswordFile = "/etc/mailserver/me@a-linder.de";
              aliases = [ "@a-linder.de" "@eloque.nz" ];
            };
            "no-reply@eloque.nz" = {
              hashedPasswordFile = "/etc/mailserver/no-reply@eloque.nz";
              sendOnly = true;
            };
          };
          forwards = {
            "kaffee@eloque.nz" = [ "me@a-linder.de" "yasmin.l.schweiger@gmail.com" ];
            "netflix@eloque.nz" = [ "me@a-linder.de" "marion.linder@gmx.de" ];
          };
        })
        ./services/mollysocket
      ];
      targetHost = "93.177.65.105";
      cache = false;
      tags = [ "public" "netcup" "stateful" ];
      hwProfile = ./profiles/netcup-11;
      sv = "25.05";
    };

    mail-old = {
      targetHost = "89.58.52.13";
      cache = false;
      tags = [ "public" "netcup" "stateful" ];
      hwProfile = ./profiles/netcup-10;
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

    recipes = {
      services = [ ./services/tandoor ];
      targetHost = "10.0.0.244";
      tags = [ "infra" "public" ];
      sv = "24.05";
    };

    rproxy = {
      services = [ ./services/rproxy ];
      targetHost = "10.0.0.128";
      tags = [ "infra" "public" ];
      sv = "23.05";
    };

    vault = {
      services = [ (import ./services/vaultwarden { domain = "eloque.nz"; mailHost = "eloque.nz"; }) ];
      targetHost = "10.0.0.252";
      tags = [ "public" "stateful" ];
      sv = "23.05";
    };

    videos = {
      services = [ ./services/jellyfin ];
      targetHost = "10.0.0.242";
      tags = [ "public" "stateful" ];
      sv = "24.05";
    };
  };
}
