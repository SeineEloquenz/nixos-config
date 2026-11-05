{ lib, hostsInfo, hypervisor, ... }:
{
  resource.proxmox_apt_standard_repository.no_subscription = {
    node = hypervisor.name;
    handle = "no-subscription";
  };

  resource.proxmox_virtual_environment_dns.${hypervisor.name} = {
    node_name = hypervisor.name;
    domain = lib.removePrefix "${hypervisor.name}." hypervisor.fqdn;
    servers = hostsInfo.nameservers;
  };

  resource.proxmox_virtual_environment_hosts.${hypervisor.name} = {
    node_name = hypervisor.name;
    entry = [
      { address = "127.0.0.1"; hostnames = [ "localhost.localdomain" "localhost" ]; }
      { address = hostsInfo.hosts."${hypervisor.name}.pve".targetHost; hostnames = [ hypervisor.fqdn hypervisor.name ]; }
      { address = "::1"; hostnames = [ "ip6-localhost" "ip6-loopback" ]; }
      { address = "fe00::0"; hostnames = [ "ip6-localnet" ]; }
      { address = "ff00::0"; hostnames = [ "ip6-mcastprefix" ]; }
      { address = "ff02::1"; hostnames = [ "ip6-allnodes" ]; }
      { address = "ff02::2"; hostnames = [ "ip6-allrouters" ]; }
      { address = "ff02::3"; hostnames = [ "ip6-allhosts" ]; }
    ];
  };

  resource.proxmox_virtual_environment_time.${hypervisor.name} = {
    node_name = hypervisor.name;
    time_zone = "Etc/UTC";
  };

  resource.proxmox_cluster_options.options.keyboard = "de";
}
