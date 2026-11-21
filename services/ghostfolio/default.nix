{ config
, lib
, inputs
, ... }:
let
  inherit (lib.mine) sso;

  rootUrl = "https://depot.eloque.nz";
in
{
  imports = [
    ./module.nix
    inputs.trackinsight-proxy.nixosModules.default
  ];

  sops.secrets.oidc-ghostfolio = sso.secret "ghostfolio";
  sops.templates."ghostfolio-oidc.env".content = ''
    OIDC_CLIENT_SECRET=${config.sops.placeholder.oidc-ghostfolio}
  '';

  sops.secrets.ghostfolio-env = {
    sopsFile = lib.mine.secretFile "depot/ghostfolio-env";
    format = "binary";
  };

  services.ghostfolio = {
    enable = true;

    settings = {
      ROOT_URL = rootUrl;
      NO_COLOR = true;

      ENABLE_FEATURE_AUTH_OIDC = true;
      ENABLE_FEATURE_AUTH_TOKEN = !sso.only;
      OIDC_ISSUER = sso.issuer "ghostfolio";
      OIDC_CLIENT_ID = "ghostfolio";
      OIDC_CALLBACK_URL = "${rootUrl}/api/auth/oidc/callback";
    };

    environmentFiles = [
      config.sops.secrets.ghostfolio-env.path
      config.sops.templates."ghostfolio-oidc.env".path
    ];
  };

  systemd.services.ghostfolio.restartTriggers = [
    config.sops.templates."ghostfolio-oidc.env".content
  ];

  services.trackinsight-proxy.enable = true;
}
