{ config, hostsInfo, ... }:

let
  port = 8501;
in
{
  networking.firewall.allowedTCPPorts = [ port ];

  # pull-through cache for cache.nixos.org, so the slow uplink fetches every
  # path once. Narinfos stay signed by cache.nixos.org, clients verify them.
  services.nginx = {
    enable = true;

    proxyCachePath.nix = {
      enable = true;
      keysZoneName = "nix";
      keysZoneSize = "100m";
      maxSize = "50g";
      inactive = "365d";
      useTempPath = false;
    };

    virtualHosts."${config.networking.hostName}.${hostsInfo.internalDomain}" = {
      listen = [ { addr = "0.0.0.0"; inherit port; ssl = true; } ];
      onlySSL = true;
      enableACME = true;

      locations."/".extraConfig = ''
        proxy_pass https://cache.nixos.org;
        proxy_set_header Host cache.nixos.org;
        proxy_ssl_server_name on;

        proxy_cache nix;
        proxy_cache_key $uri;
        proxy_cache_valid 200 365d;
        proxy_cache_valid 404 1m;
        proxy_cache_use_stale error timeout;

        # one upstream fetch per path while others wait, kept below lix's
        # 300s stalled-download-timeout since waiting clients get no bytes
        proxy_cache_lock on;
        proxy_cache_lock_timeout 4m;
        proxy_cache_lock_age 4m;
      '';
    };
  };
}
