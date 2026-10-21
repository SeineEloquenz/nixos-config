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

in
{
  imports = [ ./backup.nix ];

  services.fleetTelemetry.endpoint = "otlp.eloque.nz:4317";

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
  # Mitigates CVE-2026-109618 and CVE-2026-109619. Remove once nixpkgs ships the fixed PHP releases.
  services.phpfpm.pools.roundcube.phpOptions = ''
    session.upload_progress.enabled = Off
  '';

  services.nginx.enable = true;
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
