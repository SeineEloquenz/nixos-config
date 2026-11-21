{ ip
, domain
, hostIps
, overrides ? {}
, adBlock ? false
, allowedSubnets ? [] }:

{ pkgs, lib, ... }:

let

  ignores = [ "click.discord.com" ];

  adblockLocalZones = pkgs.runCommand "unbound-zones-adblock" { } ''
    ${lib.getExe pkgs.gawk} '{sub(/\r$/,"")} {sub(/^127\.0\.0\.1/,"0.0.0.0")} BEGIN { OFS = "" } NF == 2 && $1 == "0.0.0.0" { print "local-zone: \"", $2, "\" static"}' ${pkgs.stevenblack-blocklist}/hosts | tr '[:upper:]' '[:lower:]' | sort -u | grep -v ${lib.concatStringsSep "|" ignores } >  $out
  '';

  hosts = [
    "\"${localRecords}\""
  ] ++ lib.optional adBlock "\"${adblockLocalZones}\"";

  localRecords = let
    mkEntry = subdomain: host: "local-data: \"${subdomain}.${domain} A ${toString host}\"";
    entries = lib.mapAttrsToList mkEntry hostIps
      ++ lib.mapAttrsToList (name: ip: "local-data: \"${name} A ${ip}\"") overrides;
  in pkgs.writeText "routing" (lib.concatStringsSep "\n" entries);

in {

  networking.firewall.allowedUDPPorts = [ 53 ];
  networking.firewall.allowedTCPPorts = [ 53 ];

  services.unbound = {
    enable = true;

    settings = {

      server = {
        interface = [ "127.0.0.1" "::1" ip ];
        access-control = map (net: "${net} allow") ([ "127.0.0.0/8" "::1/128" ] ++ allowedSubnets);
        include = hosts; 

        prefetch = "yes";
        prefetch-key = "yes";

        msg-cache-size = "128m";
        rrset-cache-size = "256m";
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
