{
  modulesPath,
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    "${modulesPath}/virtualisation/proxmox-image.nix"
  ];

  proxmox = {
    cloudInit.enable = false;

    qemuConf = {
      name = config.networking.hostName;
    };

    qemuExtraConf = {
      cpu = "x86-64-v2-AES";
      onboot = 1;
    };
  };

  system.build.qcow2 = import "${modulesPath}/../lib/make-disk-image.nix" {
    inherit config lib pkgs;
    inherit (config.virtualisation) diskSize;
    inherit (config.proxmox) partitionTableType;
    inherit (config.proxmox.qemuConf) additionalSpace bootSize;
    format = "qcow2-compressed";
  };
}
