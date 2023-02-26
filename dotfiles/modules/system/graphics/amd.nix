{ config, pkgs, lib, inputs, ... }:

{
  config = lib.mkIf config.system.graphics.amd {
    services.xserver.videoDrivers = [ "modesetting" ];

    systemd.tmpfiles.rules = [
      "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.hip}"
    ];

    environment.systemPackages = with pkgs; [
      radeontop
    ];
  };
}
