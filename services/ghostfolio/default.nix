{ config
, lib
, ... }:
let
  inherit (lib.mine) sso;

  version = "3.90.0";
  dataDir = "/var/lib/ghostfolio";
in
{
  imports = [
    (lib.mine.dockerCompose {
      name = "ghostfolio";
      inherit version;
      composeFile = ./docker-compose.yml;
      secretEnvFiles = [ "/etc/ghostfolio/secrets.env" ];
      restartTriggers = [ config.sops.templates."ghostfolio-oidc.env".content ];
      env = ''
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
    })
  ];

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
}
