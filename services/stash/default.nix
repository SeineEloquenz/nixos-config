{ config, lib, hostsInfo, ... }:

let
  cfg = config.services.stash;

  mkSecret = name: {
    sopsFile = lib.mine.secretFile "trove/${name}";
    format = "binary";
    owner = cfg.user;
  };
in
{
  sops.secrets = {
    stash-jwt-secret = mkSecret "stash-jwt-secret";
    stash-session-key = mkSecret "stash-session-key";
    stash-password = mkSecret "stash-password";
  };

  services.stash = {
    enable = true;

    mutablePlugins = true;
    mutableScrapers = true;

    username = "user";
    passwordFile = config.sops.secrets.stash-password.path;
    jwtSecretKeyFile = config.sops.secrets.stash-jwt-secret.path;
    sessionStoreKeyFile = config.sops.secrets.stash-session-key.path;

    settings = {
      host = "127.0.0.1";
      port = 9999;
      stash = [ { path = "${cfg.dataDir}/content"; } ];
      blobs_path = cfg.settings.generated;
    };
  };

  # the module mounts libraries read-only, which breaks deleting files from the UI
  systemd.services.stash.serviceConfig.BindReadOnlyPaths = lib.mkForce [ ];

  networking.firewall.allowedTCPPorts = [ 443 ];

  services.nginx = {
    enable = true;

    clientMaxBodySize = "50M";

    virtualHosts."${config.networking.hostName}.${hostsInfo.internalDomain}" = {
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString cfg.settings.port}";
        proxyWebsockets = true;
      };
    };
  };
}
