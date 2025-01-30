{ config, pkgs, ... }:

{
  imports = [
    ./../../conditionals/gaming
  ];

  boot.kernelParams = [
    # https://forum.manjaro.org/t/amd-gpu-glitches-with-kernel-6-11/171197/10
    "amdgpu.dcdebugmask=0x10"
  ];

  system.graphics.vendor = "amd";
}
