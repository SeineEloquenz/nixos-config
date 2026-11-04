{ config, lib, ... }:
let
  hasCerts = config.security.acme.certs != { };
in
{
  options.services.nginx.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      options.allowPlainHttp = lib.mkEnableOption "serving this virtual host without TLS beyond loopback";
      config.acmeRoot = lib.mkDefault null;
    });
  };

  config = {
    assertions = lib.mapAttrsToList (name: vhost: {
      assertion = vhost.forceSSL || vhost.onlySSL || vhost.allowPlainHttp
        || (vhost.listen != [ ] && lib.all (l: lib.elem l.addr [ "127.0.0.1" "[::1]" ]) vhost.listen);
      message = "nginx virtual host ${name} serves plain HTTP beyond loopback. Enable TLS or set allowPlainHttp.";
    }) (lib.optionalAttrs config.services.nginx.enable config.services.nginx.virtualHosts);

    security.acme = {
      acceptTerms = true;
      defaults = {
        email = "seine@eloque.nz";
        # server = "https://acme-staging-v02.api.letsencrypt.org/directory";
      } // lib.optionalAttrs hasCerts {
        dnsProvider = "desec";
        environmentFile = config.sops.secrets.desec-acme-token.path;
      };
    };

    sops.secrets = lib.mkIf hasCerts {
      desec-acme-token = {
        sopsFile = lib.mine.secretFile "${config.networking.hostName}/desec-acme-token";
        format = "binary";
      };
    };
  };
}
