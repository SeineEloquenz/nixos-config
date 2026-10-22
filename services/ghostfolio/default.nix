{ config
, lib
, pkgs
, ... }:
let
  inherit (lib.mine) sso;

  version = "3.90.0";
  dataDir = "/var/lib/ghostfolio";

  dockerPkg = pkgs.docker;
  docker = "${dockerPkg}/bin/docker";
in
{
  virtualisation.docker = {
    enable = true;
    package = dockerPkg;

  };

  environment.etc."ghostfolio/compose.yml".source = ./docker-compose.yml;

  environment.etc."ghostfolio/public.env".text = ''
    DATA_DIR=${dataDir}
    VERSION=${version}

    COMPOSE_PROJECT_NAME=ghostfolio

    NO_COLOR=1

    # CACHE
    REDIS_HOST=redis
    REDIS_PORT=6379

    # POSTGRES
    POSTGRES_DB=ghostfolio-db
    POSTGRES_USER=user

    # VARIOUS
    ROOT_URL=https://depot.eloque.nz
    DATABASE_URL=postgresql://''${POSTGRES_USER}:''${POSTGRES_PASSWORD}@postgres:5432/''${POSTGRES_DB}?connect_timeout=300

    # AUTH
    ENABLE_FEATURE_AUTH_OIDC=true
    ENABLE_FEATURE_AUTH_TOKEN=${lib.boolToString (!sso.only)}
    OIDC_ISSUER=${sso.issuer "ghostfolio"}
    OIDC_CLIENT_ID=ghostfolio
    OIDC_CALLBACK_URL=https://depot.eloque.nz/api/auth/oidc/callback
  '';

  sops.secrets.oidc-ghostfolio = sso.secret "ghostfolio";
  sops.templates."ghostfolio-oidc.env" = {
    path = "/etc/ghostfolio/oidc.env";
    content = ''
      OIDC_CLIENT_SECRET=${config.sops.placeholder.oidc-ghostfolio}
    '';
  };

  sops.secrets.ghostfolio-env = {
    sopsFile = lib.mine.secretFile "depot/ghostfolio-env";
    format = "binary";
    path = "/etc/ghostfolio/secrets.env";
  };

  systemd.services.ghostfolio-compose = {
    restartTriggers = [
      config.environment.etc."ghostfolio/compose.yml".source
      config.environment.etc."ghostfolio/public.env".source
      config.sops.templates."ghostfolio-oidc.env".content
    ];

    description = "Ghostfolio ${version} docker compose service";
    after = [ "network.target" "docker.service" ];
    requires = [ "docker.service" ];
 
    serviceConfig = {
      # compose relays container output; docker's log driver already shipped it
      StandardOutput = "null";
      Type = "simple";
      Restart = "on-failure";
      RestartSec = 30;
      ExecStartPre = "${pkgs.bash}/bin/bash -c \"echo ${version}\"";
      ExecStart = "${docker} compose --ansi never --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml up";
      ExecStop = "${docker} compose --ansi never --env-file /etc/ghostfolio/public.env --env-file /etc/ghostfolio/secrets.env -f /etc/ghostfolio/compose.yml down";
    };

    wantedBy = [ "multi-user.target" ];
  };
}
