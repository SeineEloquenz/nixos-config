{ serverDomain
, acmeEmail
, mailDomains
, accounts
, forwards ? {} }:

{ config, lib, fleetInfo, ... }:
let

  subdomain = "mail";

in
{
  imports = [ ./backup.nix ];

  deployment.keys = lib.mapAttrs (name: value: {
    name = name;
    destDir = "/etc/mailserver";
    keyFile = lib.fleet.mkKeyFile "mail/${name}";
  }) accounts;

  mailserver = {
    enable = true;
    fqdn = "${subdomain}.${serverDomain}";
    domains = mailDomains;

    enableManageSieve = true;

    monitoring.enable = true;
    monitoring.alertAddress = "darthalex1999@gmail.com";

    fullTextSearch = {
      enable = true;
      autoIndex = true;
      indexAttachments = true;
      enforced = "body";
    };
    indexDir = "/var/lib/dovecot/indices";

    forwards = forwards;
    loginAccounts = accounts;

    certificateScheme = "acme-nginx";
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
      $config['smtp_server'] = "tls://${config.mailserver.fqdn}";
      $config['smtp_user'] = "%u";
      $config['smtp_pass'] = "%p";
    '';
  };
  services.nginx.enable = true;
  networking.firewall.allowedTCPPorts = [ 80 443 ];

  services.rspamd.overrides."whitelist.conf".text = ''
    whitelist {
        rules {
            WHITELIST_OWN = {
                domains = [
                    "mondcarion.group",
                    "eloque.nz",
                    "a-linder.de"
                ];
                score = -3.0;
            }
        }
    }
  '';
}
