{ pkgs
, ... }:

{
  services.calibre-web = {
    enable = true;
    listen.port = 8083;
    openFirewall = true;

    options = {
      enableBookUploading = true;
      enableKepubify = true;
      enableBookConversion = true;
    };
  };
}
