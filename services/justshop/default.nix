{ lib
, ... }:

{
  sops.secrets.justshop = {
    sopsFile = lib.mine.secretFile "heap/justshop";
    format = "binary";
    path = "/etc/justshop";
    owner = "nginx";
  };

  services.justshop.enable = true;

  services.nginx = {
    enable = true;

    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;

    clientMaxBodySize = "50M";

    # site.nix only adds these where it owns the root location
    virtualHosts."justshop.eloque.nz" = {
      extraConfig = ''
        proxy_buffering off;
        add_header Strict-Transport-Security "max-age=31536000; includeSubdomains";
      '';

      locations."/" = {
        proxyPass = "http://127.0.0.1:3030";
        proxyWebsockets = true;

        basicAuthFile = "/etc/justshop";
      };
    };
  };
}
