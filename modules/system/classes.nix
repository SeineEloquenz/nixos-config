{ config
, lib
, ... }:

{
  options.deviceClass = lib.mkOption {
    type = lib.types.enum [ "desktop" "mobile" "server" ];
    description = "The type of device this device is.";
    default = "desktop";
  };

  config = lib.mkMerge [
    (lib.mkIf (config.deviceClass == "mobile") {
      hardware.sensor.iio.enable = true;

      services = {
        logind.settings.Login = {
           HandleLidSwitch = "suspend"; 
           HandleLidSwitchExternalPower = "ignore";
        };

        power-profiles-daemon.enable = false;

        tlp = {
          enable = true;
          settings = {
            CPU_SCALING_GOVERNOR_ON_AC = "performance";
            CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
            CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
            CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
          };
        };
      };
    })
  ];
}
