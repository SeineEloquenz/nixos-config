{ config, lib, kgs, ... }:{
  config = lib.mkIf config.system.graphics.nvidia {
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      modesetting.enable = true;
      nvidiaPersistenced = true;
    };
  };
}
