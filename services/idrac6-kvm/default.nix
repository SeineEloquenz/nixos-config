{
  networking.firewall.allowedTCPPorts = [ 8080 ];

  services.idrac6-kvm-web = {
    enable = true;
    host = "192.168.100.130";
    listen = "0.0.0.0:8080";
  };
}
