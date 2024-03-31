{ config, lib, kgs, ... }:{
  config = lib.mkIf (config.system.graphics.vendor == "nvidia") {
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      modesetting.enable = true;
      nvidiaPersistenced = true;
    };

    virtualisation.docker.enableNvidia = true;
  };
}
