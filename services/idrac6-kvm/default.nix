{ config, hostsInfo, inputs, lib, pkgs, ... }:
let
  port = 8080;

  buildSystem = "x86_64-linux";

  inherit (hostsInfo) lan vpn;

  allowFrom = [ lan.cidr ] ++ map vpn.ip (lib.remove "pbs" (lib.attrNames vpn.peers));
in
{
  services.idrac6-kvm-web = {
    enable = true;
    host = hostsInfo.hosts.idrac-0.targetHost;
    listen = "127.0.0.1:${toString port}";

    package = lib.mkIf (pkgs.stdenv.hostPlatform.system != buildSystem) (
      (import inputs.nixpkgs { localSystem = buildSystem; crossSystem = pkgs.stdenv.hostPlatform; }).callPackage
        "${inputs.idrac-kvm}/nix/package.nix"
        {
          pname = "idrac6-kvm-web";
          src = inputs.idrac-kvm;
        }
    );
  };

  networking.firewall.allowedTCPPorts = [ 443 ];

  services.nginx = {
    enable = true;

    virtualHosts."${config.networking.hostName}.${hostsInfo.internalDomain}" = {
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        proxyWebsockets = true;
        extraConfig = lib.concatMapStrings (addr: "allow ${addr};\n") allowFrom + "deny all;";
      };
    };
  };
}
