interface:
{ config, lib, hostsInfo, ... }:

{
  networking.useDHCP = false;
  networking.defaultGateway = { address = hostsInfo.guestNet.gateway; inherit interface; };
  networking.nameservers = hostsInfo.nameservers;
  networking.interfaces.${interface}.ipv4 = {
    addresses = [ { address = lib.mine.hostIp config.networking.hostName; prefixLength = 32; } ];
  };
}
