{ config
, lib
, ... }:
let
  inherit (lib.mine) sso;
in
{
  sops.secrets.oidc-justshop = sso.secret "justshop";

  services.justshop = {
    enable = true;
    oidc = {
      enable = true;
      issuer = sso.issuer "justshop";
      clientId = "justshop";
      clientSecretFile = config.sops.secrets.oidc-justshop.path;
    };
  };

  services.nginx = {
    enable = true;

    clientMaxBodySize = "50M";

    # site.nix only adds these where it owns the root location
    virtualHosts."justshop.eloque.nz" = {
      extraConfig = ''
        proxy_buffering off;
        add_header Strict-Transport-Security "max-age=31536000; includeSubdomains";
      '';

      locations."/" = {
        proxyPass = "http://${config.services.justshop.listen}";
        proxyWebsockets = true;
      };
    };
  };
}
