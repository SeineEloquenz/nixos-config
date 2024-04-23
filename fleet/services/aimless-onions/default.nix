{
  virtualisation.docker = {
    enable = true;
  };

  networking.firewall.allowedTCPPorts = [
    3005 3006 3007 3008 3009
    4011 4012 4013 4014 4015
    4016 4017 4018 4019 4020
  ];
}
