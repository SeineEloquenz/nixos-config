{ config
, ... }:

{
  services.fleetTelemetry.enable = true;

  networking.firewall.allowedTCPPorts = [ 8501 ];

  services.ncps = {
    enable = true;

    cache = {
      signNarinfo = false;

      hostName = config.networking.hostName;
      maxSize = "50G";

      upstream.urls = [
        "https://cache.nixos.org"
        "https://seineeloquenz.cachix.org"
      ];
      upstream.publicKeys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "seineeloquenz.cachix.org-1:OmKY3kSYOO2k8x4ay0NMfA4Qp1hEQu6yHxV+zfTuDxI="
      ];
    };
  };
}
