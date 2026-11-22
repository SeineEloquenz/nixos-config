{ lib, hostsInfo, hypervisor, guests, servers, tf, ... }:
let
  target = g: if g ? lxc then { container_id = g.guestId; } else { vm_id = g.guestId; };

  drop = dest: { type = "out"; action = "DROP"; inherit dest; };

  needs = lib.mapAttrs (name: _: servers.${name}.config.networking.mesh.needs)
    (lib.filterAttrs (name: _: servers ? ${name}) guests);

  consumers = target: port: lib.attrNames (lib.filterAttrs
    (_: n: lib.elem port (n.${target} or [ ])) needs);

  accept = target: port: {
    type = "in"; action = "ACCEPT"; proto = "tcp"; dport = toString port;
    source = lib.concatMapStringsSep "," (c: guests.${c}.targetHost) (consumers target port);
    comment = "From ${lib.concatStringsSep ", " (consumers target port)}";
  };

  neededPorts = target: lib.unique (lib.concatMap (n: n.${target} or [ ]) (lib.attrValues needs));

  # the gateway is exempt because routed LAN, VPN and hairpinned traffic can arrive from it
  ingress = name:
    map (accept name) (neededPorts name)
    ++ [
      { type = "in"; action = "ACCEPT"; source = hostsInfo.guestNet.gateway; }
      { type = "in"; action = "DROP"; source = hostsInfo.guestNet.cidr; comment = "Guests reach only what they need"; }
    ];
in
{
  resource.proxmox_virtual_environment_firewall_rules = lib.mapAttrs (name: g: target g // {
    node_name = hypervisor.name;
    rule = [{ security_group = tf "proxmox_virtual_environment_cluster_firewall_security_group.egress.name"; }]
      ++ ingress name;
  }) guests // {
    ${hypervisor.name} = {
      node_name = hypervisor.name;
      rule = [
        { type = "in"; action = "ACCEPT"; macro = "SSH"; }
        { type = "in"; action = "ACCEPT"; proto = "tcp"; dport = "8006"; comment = "Web UI and API"; }
        { type = "in"; action = "ACCEPT"; proto = "tcp"; dport = "3128"; comment = "SPICE proxy"; }
        { type = "in"; action = "ACCEPT"; macro = "Ping"; }
      ];
    };
  };

  resource.proxmox_node_firewall.${hypervisor.name} = {
    node_name = hypervisor.name;
    enabled = true;
    depends_on = [ "proxmox_virtual_environment_firewall_rules.${hypervisor.name}" ];
  };

  # the input policy applies to rack-0 itself, guests set their own
  resource.proxmox_virtual_environment_cluster_firewall.cluster = {
    enabled = true;
    input_policy = "DROP";
    output_policy = "ACCEPT";
    depends_on = [ "proxmox_node_firewall.${hypervisor.name}" ];
  };

  resource.proxmox_virtual_environment_cluster_firewall_security_group.egress = {
    name = "egress";
    comment = "No new connections from guests to private networks besides the guest network";
    rule = [
      (drop hostsInfo.guestNet.gateway)
      { type = "out"; action = "ACCEPT"; dest = hostsInfo.guestNet.cidr; }
      (drop "10.0.0.0/8")
      (drop "172.16.0.0/12")
      (drop "192.168.0.0/16")
    ];
  };

  resource.proxmox_virtual_environment_firewall_ipset = lib.mapAttrs (_: g: target g // {
    node_name = hypervisor.name;
    name = "ipfilter-net0";
    cidr = [{ name = g.targetHost; }];
  }) guests;

  resource.proxmox_virtual_environment_firewall_options = lib.mapAttrs (name: g: target g // {
    node_name = hypervisor.name;
    enabled = true;
    input_policy = "ACCEPT";
    output_policy = "ACCEPT";
    ipfilter = true;
    macfilter = true;
    radv = false;
    # an ipfilter without this set drops every IPv4 packet the guest sends
    depends_on = [ "proxmox_virtual_environment_firewall_ipset.${name}" "proxmox_virtual_environment_firewall_rules.${name}" ];
  }) guests;
}
