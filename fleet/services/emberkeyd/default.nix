{
  networking.firewall.allowedTCPPorts = [ 3030 ];

  services.emberkeyd.enable = true;
}
