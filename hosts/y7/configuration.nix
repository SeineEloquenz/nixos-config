{ config, pkgs, ... }:

{
  boot.kernelParams = [
    # https://forum.manjaro.org/t/amd-gpu-glitches-with-kernel-6-11/171197/10
    "amdgpu.dcdebugmask=0x10"
  ];

  swapDevices = [ { device = "/var/lib/swapfile"; size = 16 * 1024; } ];

  system.graphics.vendor = "amd";
  system.graphics.multilib = false;
}
