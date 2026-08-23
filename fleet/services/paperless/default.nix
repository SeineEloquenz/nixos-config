{ domain }:
{ config, lib, ... }:
{
  networking.firewall.allowedTCPPorts = [ 8000 ];

  services.paperless = {
    enable = true;

    address = "0.0.0.0";
    port = 8000;

    settings = {
      # Run sudo -u paperless /var/lib/paperless-manage createsuperuser to initially create the account
      PAPERLESS_URL = "https://docs.${domain}";
      PAPERLESS_ADMIN_USER = "SeineEloquenz";

      PAPERLESS_OCR_LANGUAGE = "deu+eng";
      PAPERLESS_OCR_SKIP_ARCHIVE_FILE = "with_text";

      PAPERLESS_ENABLE_COMPRESSION = false; #nginx does compression which is more efficient
    };
  };
}
