{ config
, lib
, modulesPath
, ... }:

{
  imports = [
    "${modulesPath}/virtualisation/proxmox-lxc.nix"
  ];

  proxmoxLXC = {
    manageNetwork = true;
    manageHostName = true;
  };

  networking.useDHCP = false;
  networking.defaultGateway = { address = lib.mine.hostGateway config.networking.hostName; interface = "eth0"; };
  networking.nameservers = [ "1.1.1.1" ];
  networking.interfaces.eth0.ipv4 = {
    addresses = [ { address = lib.mine.hostIp config.networking.hostName; prefixLength = 32; } ];
  };
}
