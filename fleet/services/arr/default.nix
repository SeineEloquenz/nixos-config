{
  nixarr = {
    enable = true;
    mediaDir = "/var/lib/nixarr/media";
    stateDir = "/var/lib/nixarr/state";

    vpn = {
      enable = true;
      wgConf = "/etc/mullvad.conf";
    };

    jellyfin.enable = true;

    transmission = {
      enable = true;
      vpn.enable = true;
#      peerPort = 50000; # Set this to the port forwarded by your VPN
    };

    bazarr.enable = true;
    sonarr.enable = true;
    radarr.enable = true;
    prowlarr.enable = true;
    jellyseerr.enable = true;
    recyclarr.enable = true;
  };

  services.flaresolverr = {
    enable = true;
    openFirewall = true;
  };
}
