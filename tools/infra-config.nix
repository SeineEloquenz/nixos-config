{ pkgs
, lib
, terranix
, hostsInfo
, servers
}:

let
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
pkgs.linkFarm "infra-config" {
  "config.tf.json" = config;
  "guests.json" = guests;
  hypervisor = pkgs.writeText "hypervisor" hostsInfo.hypervisor.fqdn;
}
