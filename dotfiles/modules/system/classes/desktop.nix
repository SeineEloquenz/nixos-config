{ config, lib, ... }:
{
  config = lib.mkIf (config.deviceClass == "desktop") {
    powerManagement.cpuFreqGovernor = "schedutil";
  };
}
