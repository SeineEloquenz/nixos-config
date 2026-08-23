{ domain
, mailHost }:

{ lib, ... }:

{
  sops.secrets.vaultwarden = {
    sopsFile = lib.fleet.secretFile "vault/vaultwarden.env";
    format = "binary";
    path = "/etc/vaultwarden.env";
    owner = "vaultwarden";
    group = "vaultwarden";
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
      SMTP_PORT = 465;
      SMTP_SECURITY = "force_tls";
      SMTP_USERNAME = "no-reply@${mailHost}";
    };
    environmentFile = "/etc/vaultwarden.env";

    backupDir = "/var/lib/vaultwardenbackup";
  };
}
