{
  serverDomain,
  mailDomains,
  accounts,
  forwards ? { },
}:

{
  lib,
  hostsInfo,
  ...
}:
let

  subdomain = "mail";
  fqdn = "${subdomain}.${serverDomain}";

in
{
  imports = [ ./backup.nix ];

  services.fleetTelemetry.endpoint = "${hostsInfo.otlpDomain}:4317";

  services.knot-resolver.enable = true;

  sops.secrets = lib.mapAttrs (name: value: {
    sopsFile = lib.mine.secretFile "mail/${name}";
    format = "binary";
    path = "/etc/mailserver/${name}";
  }) accounts;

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
}
