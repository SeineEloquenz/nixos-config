{ ... }:
let

  user = "alexa";
  host = "mondcarion.group";

in {
  deployment.keys.vaultwarden = {
    name = "vaultwarden.env";
    destDir = "/etc";
    user = "vaultwarden";
    group = "vaultwarden";
    keyFile = "/home/${user}/.fleet/secrets/vaultwarden.env";
  };

  networking.firewall.allowedTCPPorts = [ 8000 3012 ];

  services.vaultwarden = {
    enable = true;

    config = {
      ROCKET_ADDRESS = "0.0.0.0";
      ROCKET_LOG = "critical";
      WEBSOCKET_ENABLED = true;
      SIGNUPS_ALLOWED = false;
      DOMAIN = "https://pass.${host}";
      SMTP_HOST = "mail.${host}";
      SMTP_FROM = "no-reply@${host}";
      SMTP_PORT = 587;
      SMTP_SECURITY = "starttls";
      SMTP_USERNAME = "no-reply@${host}";
    };
    environmentFile = "/etc/vaultwarden.env";

    backupDir = "/var/lib/vaultwardenbackup";
  };
}
