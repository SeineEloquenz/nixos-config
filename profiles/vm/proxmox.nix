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

  proxmox.cloudInit.enable = false;

  system.build.qcow2 = import "${pkgs.path}/nixos/lib/make-disk-image.nix" {
    inherit config lib pkgs;
    inherit (config.virtualisation) diskSize;
    inherit (config.proxmox) partitionTableType;
    inherit (config.proxmox.qemuConf) additionalSpace bootSize;
    format = "qcow2-compressed";
  };
}
