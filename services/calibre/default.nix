{ pkgs
, ... }:

{
  services.calibre-web = {
    enable = true;

    calibrePackage = pkgs.calibre-no-speech;

    package = pkgs.calibre-web.overridePythonAttrs (old: rec {
      dependencies = old.dependencies ++ old.optional-dependencies.kobo;
    });

    listen.ip = "127.0.0.1";
    listen.port = 8083;

    options = {
      enableBookUploading = true;
      enableBookConversion = true;
      enableKepubify = false;
      calibreLibrary = "/var/lib/calibre";
    };
  };

  # The pre-start migration loads the whole app from a cold cache after each deploy.
  systemd.services.calibre-web.serviceConfig.TimeoutStartSec = "5min";

  services.nginx.virtualHosts."books.eloque.nz".locations."/".extraConfig = ''
    proxy_busy_buffers_size 1024k;
    proxy_buffers 4 512k;
    proxy_buffer_size 1024k;
  '';
}
