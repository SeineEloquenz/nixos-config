{ hostsInfo, ... }:
{
  networking.firewall.allowedTCPPorts = [ 8080 ];

  services.idrac6-kvm-web = {
    enable = true;
    host = hostsInfo.hosts.idrac-0.targetHost;
    listen = "0.0.0.0:8080";
  };
}
