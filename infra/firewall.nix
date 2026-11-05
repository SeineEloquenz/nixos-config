{ lib, node, guests, ... }:
let
  guestNet = "10.0.0.0/24";

  target = g: if g.lxc then { container_id = g.id; } else { vm_id = g.id; };

  drop = dest: { type = "out"; action = "DROP"; inherit dest; };
in
{
  # with the node firewall on, the cluster input policy would also apply to rack-0 itself
  resource.proxmox_node_firewall.${node.name} = {
    node_name = node.name;
    enabled = false;
  };

  resource.proxmox_virtual_environment_cluster_firewall.cluster = {
    enabled = true;
    input_policy = "ACCEPT";
    output_policy = "ACCEPT";
    depends_on = [ "proxmox_node_firewall.${node.name}" ];
  };

  resource.proxmox_virtual_environment_cluster_firewall_security_group.egress = {
    name = "egress";
    comment = "No new connections from guests to private networks besides the guest network";
    rule = [
      (drop "10.0.0.1")
      { type = "out"; action = "ACCEPT"; dest = guestNet; }
      (drop "10.0.0.0/8")
      (drop "172.16.0.0/12")
      (drop "192.168.0.0/16")
    ];
  };

  resource.proxmox_virtual_environment_firewall_ipset = lib.mapAttrs (_: g: target g // {
    node_name = node.name;
    name = "ipfilter-net0";
    cidr = [{ name = g.ip; }];
  }) guests;

  resource.proxmox_virtual_environment_firewall_rules = lib.mapAttrs (_: g: target g // {
    node_name = node.name;
    rule = [{ security_group = "\${proxmox_virtual_environment_cluster_firewall_security_group.egress.name}"; }];
  }) guests;

  resource.proxmox_virtual_environment_firewall_options = lib.mapAttrs (name: g: target g // {
    node_name = node.name;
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
