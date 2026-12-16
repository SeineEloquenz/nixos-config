{
  serverDomain,
  mailDomains,
  accounts,
  forwards ? { },
}:

{
  config,
  lib,
  hostsInfo,
  ...
}:
let

  subdomain = "mail";
  fqdn = "${subdomain}.${serverDomain}";

  dkimSecret = domain: "dkim-${domain}";

in
{
  imports = [ ./backup.nix ];

  options.mailserver.dkim.domains = lib.mkOption {
    type = with lib.types; attrsOf (submodule {
      options.selectors = lib.mkOption {
        type = attrsOf (submodule {
          options.publicKey = lib.mkOption {
            type = nullOr str;
            default = null;
            description = "Base64 public key published as the selector's DNS record.";
          };
        });
      };
    });
  };

  config = {
    services.fleetTelemetry.endpoint = "${hostsInfo.otlpDomain}:4317";

    services.knot-resolver.enable = true;

    sops.secrets = lib.mapAttrs (name: value: {
      sopsFile = lib.mine.secretFile "mail/${name}";
      format = "binary";
      path = "/etc/mailserver/${name}";
    }) accounts // lib.genAttrs (map dkimSecret mailDomains) (name: {
      sopsFile = lib.mine.secretFile "mail/${name}";
      format = "binary";
      owner = config.services.rspamd.user;
      restartUnits = [ "rspamd.service" ];
    });

    mailserver = {
      inherit accounts forwards fqdn;
      enable = true;

      stateVersion = 5;

      domains = mailDomains;

      messageSizeLimit = 52428800;

      listeners.manageSieve.enable = true;

      fullTextSearch = {
        enable = true;
        autoIndex = true;
      };
      indexDir = "/var/lib/dovecot/indices";

      x509.useACMEHost = fqdn;

      dkim.domains = lib.genAttrs mailDomains (domain: {
        selectors.mail = {
          keyFile = config.sops.secrets.${dkimSecret domain}.path;
          publicKey = lib.fileContents ./dkim/${domain}.pub;
        };
      });
    };

    services.rspamd.locals."whitelist.conf".text = ''
      rules {
          WHITELIST_OWN = {
              domains = [
                  "eloque.nz",
                  "a-linder.de",
              ];
              score = -25.0;
          }
      }
    '';
  };
}
