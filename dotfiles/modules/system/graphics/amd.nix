{ config, pkgs, lib, inputs, ... }:

{
  config = lib.mkIf config.system.graphics.amd {
    boot.initrd.kernelModules = [ "amdgpu" ];

    services.xserver.videoDrivers = [ "amdgpu" ];

    systemd.tmpfiles.rules = [
      "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.hip}"
    ];

    environment.systemPackages = with pkgs; [
      radeontop
    ];
  };
}
