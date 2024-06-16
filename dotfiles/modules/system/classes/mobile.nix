{ config, lib, ... }:

{
  config = lib.mkIf (config.deviceClass == "mobile") {
    hardware.sensor.iio.enable = true;

    services = {
      power-profiles-daemon.enable = false;

      thermald.enable = true;

      tlp = {
        enable = true;
        settings = {
          CPU_SCALING_GOVERNOR_ON_AC = "performance";
          CPU_SCALING_GOVERNOR_ON_BAT = "schedutil";
        };
      };
    };
  };
}
