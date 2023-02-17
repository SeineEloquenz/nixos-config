{ config, pkgs, lib, inputs, ... }:

let

  mesaGitApplier = base: base.mesa.overrideAttrs (fa: {
    version = "git";
    src = inputs.mesa-git-src;
    buildInputs = fa.buildInputs ++ [ base.zstd base.libunwind base.lm_sensors ];
    mesonFlags = [ "-D android-libbacktrace=disabled" ] ++ fa.mesonFlags;
  });

  mesa-future = mesaGitApplier pkgs;
  mesa-future32 = mesaGitApplier pkgs.pkgsi686Linux;
in
{

  hardware.opengl = {
    package = mesa-future.drivers;
    package32 = mesa-future32.drivers;
  };

  specialisation.stable-mesa.configuration = {
    system.nixos.tags = [ "stable-mesa" ];
    hardware.opengl.package = lib.mkForce pkgs.mesa.drivers;
    hardware.opengl.package32 = lib.mkForce pkgs.pkgsi686Linux.mesa.drivers;
  };

  boot.initrd.kernelModules = [ "amdgpu" ];

  services.xserver.videoDrivers = [ "amdgpu" ];

  systemd.tmpfiles.rules = [
    "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.hip}"
  ];

  environment.systemPackages = with pkgs; [
    radeontop
  ];

}
