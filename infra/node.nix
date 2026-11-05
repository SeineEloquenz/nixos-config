{ lib, hostsInfo, node, ... }:
{
  resource.proxmox_apt_standard_repository.no_subscription = {
    node = node.name;
    handle = "no-subscription";
  };

  resource.proxmox_virtual_environment_dns.${node.name} = {
    node_name = node.name;
    domain = lib.removePrefix "${node.name}." node.fqdn;
    servers = [ "1.1.1.1" "9.9.9.9" ];
  };

  resource.proxmox_virtual_environment_hosts.${node.name} = {
    node_name = node.name;
    entry = [
      { address = "127.0.0.1"; hostnames = [ "localhost.localdomain" "localhost" ]; }
      { address = hostsInfo.hosts."${node.name}.pve".targetHost; hostnames = [ node.fqdn node.name ]; }
      { address = "::1"; hostnames = [ "ip6-localhost" "ip6-loopback" ]; }
      { address = "fe00::0"; hostnames = [ "ip6-localnet" ]; }
      { address = "ff00::0"; hostnames = [ "ip6-mcastprefix" ]; }
      { address = "ff02::1"; hostnames = [ "ip6-allnodes" ]; }
      { address = "ff02::2"; hostnames = [ "ip6-allrouters" ]; }
      { address = "ff02::3"; hostnames = [ "ip6-allhosts" ]; }
    ];
  };

  resource.proxmox_virtual_environment_time.${node.name} = {
    node_name = node.name;
    time_zone = "Etc/UTC";
  };

  resource.proxmox_cluster_options.options.keyboard = "de";
}
