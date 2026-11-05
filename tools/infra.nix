{ pkgs
, lib
, terranix
, hostsInfo
, servers
}:

let
  tofu = pkgs.opentofu.withPlugins (p: [ p.bpg_proxmox pkgs.terraform-provider-desec ]);

  config = terranix.lib.terranixConfiguration {
    inherit pkgs;
    modules = [ ../infra ];
    extraArgs = { inherit hostsInfo servers; };
  };

  guests = pkgs.writeText "guests.json" (builtins.toJSON (lib.mapAttrs (_: h: {
    ip = h.targetHost;
    vmid = h.guestId;
    lxc = h ? lxc;
    devices = h.lxc.devices or [ ];
  }) (lib.filterAttrs (_: h: h ? guestId) hostsInfo.hosts)));
in
pkgs.writeShellApplication {
  name = "infra";
  runtimeInputs = [ tofu pkgs.sops pkgs.git pkgs.openssh pkgs.jq ];
  runtimeEnv = {
    INFRA_CONFIG = config;
    INFRA_GUESTS = guests;
    HYPERVISOR = hostsInfo.hypervisor.fqdn;
  };
  excludeShellChecks = [ "SC2029" ];
  text = builtins.readFile ./infra.sh;
}
