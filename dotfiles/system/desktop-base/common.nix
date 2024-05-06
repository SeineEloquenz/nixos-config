{ config, pkgs, ... }:

{
  services.earlyoom = {
    enable = true;
    enableNotifications = true;
    freeMemThreshold = 5;
  };

  boot.kernelPackages = pkgs.linuxPackages_xanmod_latest;
  services.fwupd.enable = true;

  programs.firejail = {
    enable = true;
  };

  environment.sessionVariables = rec {
    NIXOS_OZONE_WL = "1";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "de";
    variant = "";
    model = "pc105";
  };

  # Enable touchpad support (enabled default in most desktopManager).
  services.libinput.enable = true;

  services.xserver.excludePackages = with pkgs; [
    xterm
  ];

}
