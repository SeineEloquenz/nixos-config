{ lib, ... }:
let
  mkForeign = ip: {
    targetHost = ip;
    sv = "foreign";
  };

  guestId = name: ip:
    let octet = lib.removePrefix "${guestNet.prefix}." ip;
    in if lib.hasPrefix "${guestNet.prefix}." ip && lib.toInt octet >= 100
      then lib.toInt octet
      else throw "${name} needs an address in ${guestNet.prefix}.100-254, since its last octet is its guest ID";

  guestNet = rec {
    prefix = "10.0.0";
    cidr = "${prefix}.0/24";
    gateway = "${prefix}.1";
  };
in
rec {
  inherit guestNet;

  internalDomain = "i.eloque.nz";

  hypervisor = rec {
    name = "rack-0";
    fqdn = "${name}.pve.${internalDomain}";
  };

  nameservers = [ "1.1.1.1" "9.9.9.9" ];

  lan = rec {
    prefix = "192.168.100";
    cidr = "${prefix}.0/24";
  };

  vpn = rec {
    prefix = "10.100.0";
    cidr = "${prefix}.0/24";
    port = 51820;
    endpoint = "eloque.nz:${toString port}";
    serverKey = "bPmzguRkP08IsdOY36CQVVnSAoZ9I3E7rr9TRs/oDzU=";
    pskFile = "dns/wireguard-psk.yaml";
    ip = name: "${prefix}.${toString peers.${name}.id}";

    peers = {
      glados = { id = 2; publicKey = "dcibHPcaQeICuZPVzCSAdSMWFfhMu0Bm4l5jpfx6iGM="; };
      op8t   = { id = 5; publicKey = "qjLD3aZKtlPOIHFMIhOI2bdqqeawoFpqJHVnBvPiHjc="; };
      y7     = { id = 7; publicKey = "j9DoTZm9VBxNtzUMhCW/h/428ADJcPa8Z+sZ7V0XeHg="; };
      pbs    = { id = 8; publicKey = "mYFxrfw6OjL3imczKtbEAqjmZ8dqH5KT1y+45PYXdz8="; };
    };
  };

  otlpDomain = "otlp.eloque.nz";

  ssoOnly = true;

  cache = rec {
    host = "cache";
    port = 8501;
    url = "https://${host}.${internalDomain}:${toString port}";
  };

  sites = {
    "actual.eloque.nz"   = { host = "actual";    port = 3000; };
    "audio.eloque.nz"    = { host = "audio";     port = 8000; };
    "auth.eloque.nz"     = { host = "auth"; };
    "books.eloque.nz"    = { host = "books";     port = 8083; };
    "cloud.eloque.nz"    = { host = "cloud"; };
    "code.eloque.nz"     = { host = "code";      port = 3000; };
    "depot.eloque.nz"    = { host = "depot";     port = 3333; };
    "docs.eloque.nz"     = { host = "docs";      port = 8000; };
    "forms.eloque.nz"    = { host = "heap";      port = 8484; };
    "justshop.eloque.nz" = { host = "heap"; };
    "matrix.eloque.nz"   = { host = "matrix";    port = 8008; extraPorts = [ 8448 ]; };
    "music.eloque.nz"    = { host = "navidrome"; port = 4533; };
    "obs.eloque.nz"      = { host = "obs";       port = 3000; allowFrom = [ hosts.dns.targetHost ]; };
    "orca.eloque.nz"     = { host = "heap";      port = 8686; };
    "ori.eloque.nz"      = { host = "ori"; };
    "photos.eloque.nz"   = { host = "cloud";     port = 2283; };
    "podcasts.eloque.nz" = { host = "heap";      port = 3005; };
    "quits.eloque.nz"    = { host = "heap";      port = 8080; };
    "recipes.eloque.nz"  = { host = "recipes";   port = 8080; };
    "rss.eloque.nz"      = { host = "heap";      port = 9999; };
    "vault.eloque.nz"    = { host = "vault";     port = 8000; };
  };

  internalSites = lib.filterAttrs (_: site: site ? allowFrom) sites;

  routing = lib.mapAttrs' (name: value: {
    name = value.targetHost;
    value = [ "${name}.${internalDomain}" ]
      ++ lib.attrNames (lib.filterAttrs (_: site: site.host == name) internalSites);
  }) (lib.filterAttrs (name: value: value ? targetHost) hosts);

  hosts = lib.mapAttrs (name: value: (value // {
    inherit name;
    class = value.class or (if value.sv == "foreign" then "foreign" else "server");
  } // lib.optionalAttrs (value ? vm || value ? lxc) {
    guestId = guestId name value.targetHost;
  })) {

    ## Personal machines
    glados = { class = "desktop"; users = [ "alexa" ]; sv = "26.11"; };
    y7     = { class = "mobile";  users = [ "alexa" ]; sv = "26.11"; };

    ## Foreign hosts
    core-0 = mkForeign "192.168.100.1";
    core-1 = mkForeign "192.168.101.1";
    ha = mkForeign "192.168.101.129";
    pbs = mkForeign (vpn.ip "pbs");
    idrac-0 = mkForeign "192.168.100.130";
    "luks.rack-0.pve" = mkForeign "192.168.100.128";
    "rack-0.pve" = mkForeign "192.168.100.131";
    u1 = mkForeign "192.168.101.58";

    ## Nix hosts
    actual = {
      services = [ ./services/actual ];
      targetHost = "10.0.0.248";
      vm = { cores = 1; sockets = 1; memory = 1024; disk = 8; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    audio = {
      services = [ ./services/audiobookshelf ];
      targetHost = "10.0.0.243";
      vm = { cores = 1; sockets = 1; memory = 1024; disk = 37; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    auth = {
      services = [ (import ./services/auth { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.238";
      vm = { cores = 1; sockets = 1; memory = 1024; disk = 8; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    books = {
      services = [ ./services/calibre ];
      targetHost = "10.0.0.239";
      vm = { cores = 2; sockets = 1; memory = 2048; disk = 22; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    cache = {
      services = [ ./services/cache ];
      targetHost = "10.0.0.129";
      vm = { cores = 6; sockets = 1; memory = 4096; disk = 69; storage = "vmpool"; };
      cache = false;
      sv = "26.11";
    };

    cloud = {
      services = [
        (import ./services/immich {} )
        (import ./services/nextcloud {
          domain = "eloque.nz";
          mailDomain = "eloque.nz";
        })
      ];
      targetHost = "10.0.0.253";
      vm = { cores = 12; sockets = 1; memory = 32768; disk = 750; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    code = {
      services = [ (import ./services/forgejo { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.245";
      vm = { cores = 2; sockets = 1; memory = 2048; disk = 50; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    depot = {
      services = [ ./services/ghostfolio ];
      targetHost = "10.0.0.240";
      vm = { cores = 2; sockets = 1; memory = 4096; disk = 10; storage = "local-zfs"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    dns = let ip = "192.168.100.132"; in {
      services = [
        (import ./services/dns {
          inherit ip;
          domain = internalDomain;
          adBlock = true;
          hostIps = lib.mapAttrs (name: value: value.targetHost) (lib.filterAttrs (n: v: v ? targetHost) hosts);
          overrides = lib.mapAttrs (_: site: hosts.${site.host}.targetHost) internalSites;
          allowedSubnets = [ lan.cidr vpn.cidr ];
        })
        ./services/dyndns
        (import ./services/wireguard { interface = "enu1u1u1"; })
        ./services/idrac6-kvm
      ];
      targetHost = ip;
      system = "aarch64-linux";
      hwProfile = ./profiles/raspi3b;
      sv = "26.11";
    };

    dyndns-0 = {
      services = [ ./services/dyndns ];
      targetHost = "10.0.0.130";
      vm = { cores = 1; sockets = 1; memory = 1024; disk = 10; storage = "local-zfs"; };
      sv = "26.11";
    };

    docs = {
      services = [ (import ./services/paperless { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.250";
      vm = { cores = 8; sockets = 1; memory = 8192; disk = 19; storage = "local-zfs"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    fancontrol-0 = {
      services = [ ./services/fancontrol ];
      targetHost = "10.0.0.103";
      lxc = { cores = 1; memory = 512; swap = 512; disk = 5; storage = "local-zfs"; devices = [ "/dev/ipmi0" ]; };
      sv = "26.11";
    };

    heap = {
      services = [
        ./services/quits
        ./services/docker
        ./services/justshop
        ./services/miniflux
        ./services/filmpalast
        ./services/restock
        ./services/rpodder
        ./services/grist
        ./services/orcacloud
      ];
      targetHost = "10.0.0.241";
      vm = { cores = 6; sockets = 2; memory = 8192; disk = 26; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    mail = {
      services = [
        (import ./services/mail {
          serverDomain = "eloque.nz";
          mailDomains = [ "eloque.nz" "a-linder.de" ];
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
      tags = [ "stateful" ];
      hwProfile = ./profiles/netcup-11;
      sv = "26.11";
    };

    mail-backup = {
      services = [ (import ./services/mailBackup { mailDomain = "mail.eloque.nz"; }) ];
      targetHost = "10.0.0.247";
      vm = { cores = 2; sockets = 1; memory = 1024; disk = 11; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    matrix = {
      services = [ (import ./services/tuwunel { domain = "eloque.nz"; }) ];
      targetHost = "10.0.0.249";
      vm = { cores = 4; sockets = 1; memory = 2048; disk = 16; storage = "local-zfs"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    navidrome = {
      services = [ ./services/navidrome ];
      targetHost = "10.0.0.254";
      vm = { cores = 6; sockets = 2; memory = 4096; disk = 200; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    obs = {
      services = [ ./services/observability ];
      targetHost = "10.0.0.246";
      vm = { cores = 2; sockets = 1; memory = 8192; disk = 32; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    ori = {
      services = [ ./services/open-road-incidents ./services/open-fuel-prices ];
      targetHost = "10.0.0.237";
      vm = { cores = 4; sockets = 1; memory = 16384; disk = 150; storage = "vmpool"; };
      sv = "26.11";
    };

    recipes = {
      services = [ ./services/tandoor ];
      targetHost = "10.0.0.244";
      vm = { cores = 1; sockets = 1; memory = 1024; disk = 12; storage = "local-zfs"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    rproxy = {
      services = [ ./services/rproxy ];
      targetHost = "10.0.0.128";
      vm = { cores = 4; sockets = 1; memory = 4096; disk = 10; storage = "local-zfs"; };
      sv = "26.11";
    };

    trove = {
      services = [ ./services/stash ];
      targetHost = "10.0.0.251";
      vm = { cores = 6; sockets = 1; memory = 4096; disk = 96; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    vault = {
      services = [ (import ./services/vaultwarden { domain = "eloque.nz"; mailHost = "eloque.nz"; }) ];
      targetHost = "10.0.0.252";
      vm = { cores = 2; sockets = 1; memory = 2048; disk = 10; storage = "local-zfs"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };

    videos = {
      services = [ ];
      targetHost = "10.0.0.242";
      vm = { cores = 4; sockets = 1; memory = 4096; disk = 201; storage = "vmpool"; };
      tags = [ "stateful" ];
      sv = "26.11";
    };
  };
}
