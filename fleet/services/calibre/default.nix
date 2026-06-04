{ pkgs
, ... }:

{
  services.calibre-web = {
    enable = true;

    package = pkgs.calibre-web.overridePythonAttrs (old: rec {
      dependencies = old.dependencies ++ old.optional-dependencies.kobo;
    });

    listen.ip = "0.0.0.0";
    listen.port = 8083;
    openFirewall = true;

    options = {
      enableBookUploading = true;
      enableBookConversion = true;
      enableKepubify = false;
      calibreLibrary = "/var/lib/calibre";
    };
  };
}
