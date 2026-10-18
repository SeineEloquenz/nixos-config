{ config, pkgs, ... }:

{
  imports = [
    ./../../conditionals/gaming
  ];

  system.graphics.vendor = "amd";

  hardware.amdgpu.opencl.enable = true;

  services.xmrig.settings.opencl = {
    enabled = true;
    loader = "${pkgs.ocl-icd}/lib/libOpenCL.so";
  };

  boot.kernelParams = [
    "video=DP-1:e"
    "mt7921e.disable_aspm=1"
  ];

  # Additional drives

  # SData
  fileSystems."/run/media/alexa/SData" = {
    device = "/dev/mapper/luks-SData";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-SData" = {
    device = "/dev/disk/by-partlabel/luks-SData";
    bypassWorkqueues = true;
  };

  # IData
  fileSystems."/run/media/alexa/IData" = {
    device = "/dev/mapper/luks-IData";
    fsType = "ext4";
  };

  boot.initrd.luks.devices."luks-IData" = {
    device = "/dev/disk/by-partlabel/luks-IData";
    bypassWorkqueues = true;
  };
}
