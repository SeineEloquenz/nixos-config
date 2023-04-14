{ config, pkgs, lib, inputs, ... }:

{
  config = lib.mkIf (config.system.graphics.vendor == "amd") {
    services.xserver.videoDrivers = [ "modesetting" ];

    environment.systemPackages = with pkgs; [
      radeontop
    ];
  };
}
