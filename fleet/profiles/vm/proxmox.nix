{ modulesPath
, config
, ... }:

{
  imports = [
    "${modulesPath}/virtualisation/proxmox-image.nix"
  ];

  proxmox = {
    cloudInit.enable = false;

    qemuConf = {
      name = config.networking.hostName;
    };
  };
}
