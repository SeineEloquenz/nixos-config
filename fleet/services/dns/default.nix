{ ip
, allowedSubnets ? [] }:
let
  domain = "internal.mondcarion.group";
  subnet = "192.168.178";

  routing = {
    bridge = 59;
    climate = 27;
    cloud = 253;
    core = 1;
    dns = 24;
    docker = 120;
    fancontrol-0 = 103;
    freeepic = 251;
    gate = 100;
    ha = 31;
    idrac-0 = 61;
    matrix = 124;
    mcgmobile = 32;
    navidrome = 254;
    nix-cache = 250;
    pc = 20;
    phone = 25;
    print = 28;
    "rack-0.pve" = 62;
    switch = 60;
    vault = 252;
    zenbook = 21;
  };
in
{ pkgs, ... }:

let

  adblockLocalZones = pkgs.stdenv.mkDerivation {
    name = "unbound-zones-adblock";

    src = (pkgs.fetchFromGitHub {
      owner = "StevenBlack";
      repo = "hosts";
      rev = "3.13.9";
      hash = "sha256-4CXI2vu/zBQeSzLKelaey/5WEjfroRs7LP9BvZ4CsTQ=";
    } + "/hosts");

    phases = [ "installPhase" ];

    installPhase = ''
      ${pkgs.gawk}/bin/awk '{sub(/\r$/,"")} {sub(/^127\.0\.0\.1/,"0.0.0.0")} BEGIN { OFS = "" } NF == 2 && $1 == "0.0.0.0" { print "local-zone: \"", $2, "\" static"}' $src | tr '[:upper:]' '[:lower:]' | sort -u >  $out
    '';
  };

  routingConf = pkgs.callPackage ./routing.nix { inherit domain subnet routing; };

  hosts = [
    "\"${routingConf}\""
    "\"${adblockLocalZones}\""
  ];

in {

  networking.firewall.allowedUDPPorts = [ 53 ];
  networking.firewall.allowedTCPPorts = [ 53 ];

  services.unbound = {
    enable = true;

    settings = {

      server = {
        interface = [ "127.0.0.1" ip ];
        access-control = (map (net: "${net}:0/24 allow") allowedSubnets) ++ [
          "127.0.0.0/24 allow"
          "${ip}/24 allow"
        ];
        include = hosts; 
      };

      forward-zone = [
        {
          name = ".";
          forward-addr = [
            "1.1.1.1@853#cloudflare-dns.com"
            "1.0.0.1@853#cloudflare-dns.com"
          ];
          forward-tls-upstream = "yes";
        }
      ];

    };
  };
}
