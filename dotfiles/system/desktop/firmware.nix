{ config, pkgs, ... }:

{
  services.earlyoom = {
    enable = true;
    enableNotifications = true;
    freeMemThreshold = 5;
  };

  boot.kernelPackages = pkgs.linuxPackages_xanmod_latest;
  services.fwupd.enable = true;
}
