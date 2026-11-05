{ modulesPath, ... }:

{
  imports = [
    "${modulesPath}/virtualisation/proxmox-lxc.nix"
    (import ../guest-network.nix "eth0")
  ];

  proxmoxLXC = {
    manageNetwork = true;
    manageHostName = true;
  };
}
