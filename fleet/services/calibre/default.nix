{ pkgs
, ... }:

{
  services.calibre-web = {
    enable = true;
    listen.ip = "0.0.0.0";
    listen.port = 8083;
    openFirewall = true;

    options = {
      enableBookUploading = true;
      enableKepubify = true;
      enableBookConversion = true;
    };
  };
}
