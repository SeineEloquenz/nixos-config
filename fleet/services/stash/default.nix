{ lib, ... }:

{
  deployment.keys.stashjwt = {
    name = "stashjwt";
    user = "stash";
    group = "stash";
    destDir = "/etc/stash";
    keyCommand = lib.fleet.mkKey "stashpw";
  };

  deployment.keys.stashpw = {
    name = "stashpw";
    user = "stash";
    group = "stash";
    destDir = "/etc/stash";
    keyCommand = lib.fleet.mkKey "stashjwt";
  };

  deployment.keys.stashss = {
    name = "stashss";
    user = "stash";
    group = "stash";
    destDir = "/etc/stash";
    keyCommand = lib.fleet.mkKey "stashss";
  };

  networking.firewall.allowedTCPPorts = [ 80 ];

  services.nginx = {
    enable = true;

    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;

    clientMaxBodySize = "50M";

    virtualHosts.justshop = {
      default = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:9999";
        proxyWebsockets = true;
      };

      quic = true;
    };
  };

  services.stash = {
    enable = true;

    username = "user";
    passwordFile = "/etc/stash/stashpw";
    jwtSecretKeyFile = "/etc/stash/stashjwt";
    sessionStoreKeyFile = "/etc/stash/stashss";

    settings = {
      plugins_path = lib.mkForce "/var/lib/stash/plugins";
    };
  };
}
