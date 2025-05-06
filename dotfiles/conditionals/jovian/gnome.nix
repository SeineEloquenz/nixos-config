{ lib
, config
, pkgs
, inputs
, system
, ... }:

{
  jovian.steam.desktopSession = "gnome";
  services.xserver.desktopManager.gnome.enable = true;
  services.xserver.displayManager.gdm.enable = lib.mkForce (!config.jovian.steam.autoStart);
}
