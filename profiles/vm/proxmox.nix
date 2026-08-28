{
  modulesPath,
  config,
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
}
