{ dns }:

{ config
, ... }:

{
  networking.firewall.allowedTCPPorts = [ 8501 ];

  services.ncps = {
    enable = true;

    cache.signNarinfo = false;

    cache.hostName = config.networking.hostName;
    cache.maxSize = "50G";

    upstream.caches = [ "https://cache.nixos.org" ];
    upstream.publicKeys = [ "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=" ];
  };
}
