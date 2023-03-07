{ config, lib, pkgs, ... }:

{
  imports = [
    ../../../system/desktop-base
  ];

  options.profiles.desktop.gnome = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };
    trackers = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };
  };

  config = lib.mkIf config.profiles.desktop.gnome.enable {
    # Enable the GNOME Desktop Environment.
    services.xserver.displayManager.gdm.enable = true;
    services.xserver.desktopManager.gnome.enable = true;
    programs.xwayland.enable = true;

    # Enable gnome keyring in pam
    security.pam.services.gdm.enableGnomeKeyring = true;

    # Workaround for GNOME autologin: https://github.com/NixOS/nixpkgs/issues/103746#issuecomment-945091229
    systemd.services."getty@tty1".enable = false;
    systemd.services."autovt@tty1".enable = false;

    theming.enable = true;

    environment.systemPackages = with pkgs; [
      # Gnome Software
      gnome.gnome-terminal
      gnome.gnome-tweaks
      gnome-firmware
      # Third Party software
      baobab
      gparted
    ];

    services.udev.packages = with pkgs; [
      gnome.gnome-settings-daemon
    ];

    environment.gnome.excludePackages = (with pkgs; [
      gnome-tour
      gnome-console
      orca
    ]) ++ (with pkgs.gnome; [
      epiphany # web browser
      tali # poker game
      iagno # go game
      hitori # sudoku game
      atomix # puzzle game
      yelp # gnome help
    ]);
  };

}
