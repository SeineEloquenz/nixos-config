{ config, pkgs, ... }:
let
  staging = import (builtins.fetchTarball {
    url = "https://github.com/nixos/nixpkgs/tarball/staging-next";
    sha256 = "0n6nr49pd05p4ismpl0mysm3fr5yhqsv77gyqvw9xw8gcxnq0lkv";
  }) { config = config.nixpkgs.config; };
in
{

  boot.initrd.kernelModules = [ "amdgpu" ];

  services.xserver.videoDrivers = [ "amdgpu" ];

  systemd.tmpfiles.rules = [
    "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.hip}"
  ];

  hardware.opengl.package = (pkgs.mesa.override { llvmPackages = staging.llvmPackages_15; enableOpenCL = false; }).drivers;

  hardware.opengl.extraPackages = with pkgs; [
    amdvlk
  ];
  # For 32 bit applications 
  # Only available on unstable
  hardware.opengl.extraPackages32 = with pkgs; [
    driversi686Linux.amdvlk
  ];


}
