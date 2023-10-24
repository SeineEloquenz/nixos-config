{ config, pkgs, ... }:

{
  imports = [
    ./android.nix
    ./appimage.nix
    ./printing.nix
    ./networking.nix
    ./sound.nix
  ];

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

  services.flatpak.enable = true;

  xdg.portal.enable = true;
  environment.sessionVariables = rec {
    # XDG variables
    XDG_CACHE_HOME  = "\${HOME}/.cache";
    XDG_CONFIG_HOME = "\${HOME}/.config";
    XDG_BIN_HOME    = "\${HOME}/.local/bin";
    XDG_DATA_HOME   = "\${HOME}/.local/share";

    PATH = [ 
      "\${XDG_BIN_HOME}"
    ];

    NIXOS_OZONE_WL = "1";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Configure keymap in X11
  services.xserver = {
    layout = "de";
    xkbVariant = "";
    xkbModel = "pc105";
  };

  # Enable touchpad support (enabled default in most desktopManager).
  services.xserver.libinput.enable = true;

  services.xserver.excludePackages = with pkgs; [
    xterm
  ];

}
