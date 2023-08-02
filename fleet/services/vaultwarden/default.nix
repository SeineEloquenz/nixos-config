{ domain }:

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
      DOMAIN = "https://pass.${domain}";
      SMTP_HOST = "mail.${domain}";
      SMTP_FROM = "no-reply@${domain}";
      SMTP_PORT = 587;
      SMTP_SECURITY = "starttls";
      SMTP_USERNAME = "no-reply@${domain}";
    };
    environmentFile = "/etc/vaultwarden.env";

    backupDir = "/var/lib/vaultwardenbackup";
  };
}
