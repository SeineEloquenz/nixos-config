{ lib, ... }:
{
  networking.firewall.enable = false;
  networking.resolvconf.extraOptions = [ "timeout:1" ];

  networking.useDHCP = lib.mkDefault true;
}
