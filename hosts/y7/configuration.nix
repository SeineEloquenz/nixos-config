{ config, pkgs, ... }:

{
  boot.kernelParams = [
    # https://forum.manjaro.org/t/amd-gpu-glitches-with-kernel-6-11/171197/10
    "amdgpu.dcdebugmask=0x10"
  ];

  imports = [
    ./../../conditionals/modding
  ];

  system.graphics.vendor = "amd";
  system.graphics.multilib = false;
}
