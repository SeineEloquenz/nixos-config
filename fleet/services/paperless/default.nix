{ domain }:
{ config, lib, ... }:
{
  networking.firewall.allowedTCPPorts = [ 8000 ];

  services.paperless = {
    enable = true;

    address = "0.0.0.0";
    port = 8000;

    extraConfig = {
      # Run sudo -u paperless /var/lib/paperless-manage createsuperuser to initially create the account
      PAPERLESS_URL = "https://docs.${domain}";
      PAPERLESS_ADMIN_USER = "SeineEloquenz";
      PAPERLESS_OCR_LANGUAGE = "deu+eng";
    };
  };
}
