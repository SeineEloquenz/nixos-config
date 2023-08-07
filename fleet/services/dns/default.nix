{ ip
, domain
, routing
, adBlock ? false
, allowedSubnets ? [] }:

{ pkgs, lib, ... }:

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

  hosts = [
    "\"${routingConf}\""
  ] ++ (if adBlock then [ "\"${adblockLocalZones}\"" ] else []);

  routingConf = let
    mkEntry = subdomain: host: "local-data: \"${subdomain}.${domain} A ${toString host}\"";
    entries = lib.mapAttrsToList mkEntry (lib.filterAttrs (name: value: lib.fleet.isIp value) routing);
  in pkgs.writeText "routing" (lib.concatStringsSep "\n" entries);

in {

  networking.firewall.allowedUDPPorts = [ 53 ];
  networking.firewall.allowedTCPPorts = [ 53 ];

  services.unbound = {
    enable = true;

    settings = {

      server = {
        interface = [ "127.0.0.1" ip ];
        access-control = (map (net: "${net}.0/24 allow") allowedSubnets) ++ [
          "127.0.0.0/24 allow"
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
