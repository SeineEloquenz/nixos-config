{ config
, ... }:

{
  networking.firewall.allowedTCPPorts = [ 8501 ];

  services.ncps = {
    enable = true;

    analytics.reporting.enable = false;

    cache = {
      signNarinfo = false;

      hostName = config.networking.hostName;
      maxSize = "50G";

      upstream.urls = [
        "https://cache.nixos.org"
      ];
      upstream.publicKeys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      ];
    };
  };
}
