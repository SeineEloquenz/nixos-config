{ domain
, mailHost }:

{ lib, ... }:

{
  deployment.keys.vaultwarden = {
    name = "vaultwarden.env";
    destDir = "/etc";
    user = "vaultwarden";
    group = "vaultwarden";
    keyFile = lib.fleet.mkKeyFile "vaultwarden.env";
  };

  networking.firewall.allowedTCPPorts = [ 8000 3012 ];

  services.vaultwarden = {
    enable = true;

    config = {
      ROCKET_ADDRESS = "0.0.0.0";
      ROCKET_LOG = "critical";
      WEBSOCKET_ENABLED = true;
      SIGNUPS_ALLOWED = false;
      DOMAIN = "https://vault.${domain}";
      SMTP_HOST = "mail.${mailHost}";
      SMTP_FROM = "no-reply@${mailHost}";
      SMTP_PORT = 587;
      SMTP_SECURITY = "starttls";
      SMTP_USERNAME = "no-reply@${mailHost}";
    };
    environmentFile = "/etc/vaultwarden.env";

    backupDir = "/var/lib/vaultwardenbackup";
  };
}
