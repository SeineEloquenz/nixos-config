{ serverDomain
, acmeEmail
, mailDomains
, accounts
, forwards ? {} }:

{ config, lib, fleetInfo, ... }:
let

  subdomain = "mail";
  fqdn = "${subdomain}.${serverDomain}";

in
{
  imports = [ ./backup.nix ];

  deployment.keys = lib.mapAttrs (name: value: {
    name = name;
    destDir = "/etc/mailserver";
    keyCommand = lib.fleet.mkKey "mail/${name}";
  }) accounts;

  mailserver = {
    inherit fqdn;
    enable = true;

    stateVersion = 3;

    domains = mailDomains;

    messageSizeLimit = 52428800;

    enableManageSieve = true;

    monitoring.enable = true;
    monitoring.alertAddress = "seine.eloquenz@gmail.com";

    fullTextSearch = {
      enable = true;
      autoIndex = true;
      enforced = "body";
    };
    indexDir = "/var/lib/dovecot/indices";

    forwards = forwards;
    loginAccounts = accounts;

    x509.useACMEHost = fqdn;
  };
  security.acme.acceptTerms = true;
  security.acme.defaults.email = acmeEmail;
#  security.acme.defaults.server = "https://acme-staging-v02.api.letsencrypt.org/directory";

  services.roundcube = {
    enable = true;
    # this is the url of the vhost, not necessarily the same as the fqdn of
    # the mailserver
    hostName = "${config.mailserver.fqdn}";

    plugins = [ "managesieve" ];

    extraConfig = ''
      $config['managesieve_port'] = 4190;
      $config['managesieve_host'] = "localhost";
      # starttls needed for authentication, so the fqdn required to match
      # the certificate
      $config['imap_host'] = "ssl://${config.mailserver.fqdn}";
      $config['smtp_host'] = "ssl://${config.mailserver.fqdn}";
      $config['smtp_user'] = "%u";
      $config['smtp_pass'] = "%p";
    '';
  };
  services.nginx.enable = true;
  networking.firewall.allowedTCPPorts = [ 80 443 ];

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
