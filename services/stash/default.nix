{ config, lib, hostsInfo, ... }:

let
  version = "v0.32.0";
in
{
  imports = [
    (lib.mine.dockerCompose {
      name = "stash";
      inherit version;
      composeFile = ./docker-compose.yml;
      env = ''
        STASH_VERSION=${version}
      '';
    })
  ];

  networking.firewall.allowedTCPPorts = [ 80 443 ];

  services.nginx = {
    enable = true;

    clientMaxBodySize = "50M";

    virtualHosts."${config.networking.hostName}.${hostsInfo.internalDomain}" = {
      default = true;
      forceSSL = true;
      enableACME = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:9999";
        proxyWebsockets = true;
      };
    };
  };
}
