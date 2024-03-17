{ domain }:

{ ... }:
{
  networking.firewall.allowedTCPPorts = [ 80 ];

  services.grocy = {
    enable = true;
    hostName = "grocy.${domain}";
    settings = {
      currency = "EUR";
      culture  = "en";
      calendar.firstDayOfWeek = 1;
    };
    nginx.enableSSL = false;
  };
}
