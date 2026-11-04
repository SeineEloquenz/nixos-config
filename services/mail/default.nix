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

    enableManageSieve = true;

    fullTextSearch = {
      enable = true;
      autoIndex = true;
    };
    indexDir = "/var/lib/dovecot/indices";

    x509.useACMEHost = fqdn;
  };

  services.nginx.enable = true;
  # Issues the ACME certificate used by mailserver.x509.useACMEHost.
  services.nginx.virtualHosts.${fqdn} = {
    forceSSL = true;
    enableACME = true;
    locations."/".return = "404";
  };
  networking.firewall.allowedTCPPorts = [
    80
    443
  ];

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
