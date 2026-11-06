{ hostsInfo, inputs, lib, pkgs, ... }:
{
  networking.firewall.allowedTCPPorts = [ 8080 ];

  services.idrac6-kvm-web = {
    enable = true;
    host = hostsInfo.hosts.idrac-0.targetHost;
    listen = "0.0.0.0:8080";

    package = lib.mkIf pkgs.stdenv.hostPlatform.isAarch64 (
      inputs.nixpkgs.legacyPackages.x86_64-linux.pkgsCross.aarch64-multiplatform.callPackage
        "${inputs.idrac-kvm}/nix/package.nix"
        {
          pname = "idrac6-kvm-web";
          src = inputs.idrac-kvm;
        }
    );
  };
}
