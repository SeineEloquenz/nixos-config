{ pkgs, ... }:
let

  guid = {
    owner = "root";
    mode = "0644";
    path = "/etc/secureboot/GUID";
    sopsFile = ../secrets/secureboot/GUID;
    format = "binary";
  };

  sb = name: type: {
    owner = "root";
    mode = "0400";
    path = "/etc/secureboot/keys/${name}/${name}.${type}";
    sopsFile = ../secrets/secureboot/keys/${name}/${name}.${type};
    format = "binary";
  };

in
{
#  boot.loader.systemd-boot.enable = true; #Disabled because of lanzaboote
  boot.loader.systemd-boot.editor = false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "/boot";
  boot.kernelPackages = pkgs.linuxPackages_zen;
  boot.kernel.sysctl = {
    "vm.swappiness" = 10;
  };
  boot.kernelParams = [
    "video=DP-1:e"
  ];

  #Lanzaboote
  sops.secrets = {
    sb-guid = guid;
    sb-db-key = sb "db" "key";
    sb-db-pem = sb "db" "pem";
    sb-pk-key = sb "PK" "key";
    sb-pk-pem = sb "PK" "pem";
    sb-kek-key = sb "KEK" "key";
    sb-kek-pem = sb "KEK" "pem";
  };

  boot.loader.systemd-boot.enable = false;  
  boot.initrd.systemd.enable = true;

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/etc/secureboot";
  };
}
