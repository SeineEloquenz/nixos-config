{ config, pkgs, lib, ... }:

let
  version = "v0.31.1";

  dockerPkg = pkgs.docker;
  docker = "${dockerPkg}/bin/docker";
in
{
  virtualisation.docker = {
    enable = true;
    package = dockerPkg;

  };

  networking.firewall.allowedTCPPorts = [ 80 ];

  environment.etc."stash/compose.yml".source = ./docker-compose.yml;

  environment.etc."stash/public.env".text = ''
    STASH_VERSION=${version}
  '';

  systemd.services.stash-compose = {
    restartTriggers = [
      config.environment.etc."stash/compose.yml".source
      config.environment.etc."stash/public.env".source
    ];

    description = "Stash ${version} docker compose service";
    after = [ "network.target" ];
 
    serviceConfig = {
      # compose relays container output; docker's log driver already shipped it
      StandardOutput = "null";
      Type = "simple";
      ExecStartPre = "${pkgs.bash}/bin/bash -c \"echo ${version}\"";
      ExecStart = "${docker} compose --ansi never --env-file /etc/stash/public.env -f /etc/stash/compose.yml up";
      ExecStop = "${docker} compose --ansi never --env-file /etc/stash/public.env -f /etc/stash/compose.yml down";
    };

    wantedBy = [ "multi-user.target" ];
  };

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
}
