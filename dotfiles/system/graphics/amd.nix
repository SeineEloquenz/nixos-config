{ config, pkgs, lib, inputs, ... }:

{

  boot.initrd.kernelModules = [ "amdgpu" ];

  services.xserver.videoDrivers = [ "amdgpu" ];

  systemd.tmpfiles.rules = [
    "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.hip}"
  ];

  environment.systemPackages = with pkgs; [
    radeontop
  ];

}
