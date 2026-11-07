{ config, lib, ... }:
let
  hasCerts = config.security.acme.certs != { };

  tokenFile = "${config.networking.hostName}/desec-acme-token";

  domains = lib.concatMap (cert: [ cert.domain ] ++ cert.extraDomainNames)
    (lib.attrValues config.security.acme.certs);
in
{
  options.services.nginx.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      config = {
        onlySSL = lib.mkDefault true;
        enableACME = lib.mkDefault true;
        acmeRoot = lib.mkDefault null;
        kTLS = lib.mkDefault true;
      };
    });
  };

  config = {
    services.nginx.commonHttpConfig = ''
      add_header Strict-Transport-Security "max-age=31536000; includeSubdomains";
    '';

    security.acme = {
      acceptTerms = true;
      defaults = {
        email = "seine@eloque.nz";
        # server = "https://acme-staging-v02.api.letsencrypt.org/directory";
      } // lib.optionalAttrs hasCerts {
        dnsProvider = "desec";
        # ns2.desec.org, so the propagation check sees the fresh challenge and not a cached one
        dnsResolver = "157.53.224.1:53";
        environmentFile = config.sops.secrets.desec-acme-token.path;
      };
    };

    sops.secrets = lib.mkIf hasCerts {
      desec-acme-token = {
        sopsFile = lib.mine.secretFile tokenFile;
        format = "binary";
      };
    };

    infra.desecTokens = lib.mkIf hasCerts {
      acme = {
        records = lib.genAttrs domains (domain: { name = "_acme-challenge.${domain}"; type = "TXT"; });
        secret = { file = tokenFile; format = "env"; };
      };
    };
  };
}
