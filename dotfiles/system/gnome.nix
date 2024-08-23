{ config
, pkgs
, ... }:

{
  # Enable the GNOME Desktop Environment.
  services.xserver.displayManager.gdm.enable = true;
  services.xserver.desktopManager.gnome.enable = true;
  programs.xwayland.enable = true;

  # Enable gnome keyring in pam
  security.pam.services.gdm.enableGnomeKeyring = true;

  # Workaround for GNOME autologin: https://github.com/NixOS/nixpkgs/issues/103746#issuecomment-945091229
  systemd.services."getty@tty1".enable = false;
  systemd.services."autovt@tty1".enable = false;

  environment.systemPackages = with pkgs; [
    # Gnome Software
    gnome-terminal
    gnome-tweaks
    gnome.gnome-sound-recorder
    gnome.gnome-music
    gnome-firmware
    # Third Party software
    baobab
    resources
  ];

  xdg.portal.config.common.default = [ "gnome" ];
  xdg.mime.defaultApplications = {
    "application/pdf" = "org.gnome.Evince.desktop";
    "application/x-wine-extension-ini" = "org.gnome.TextEditor.desktop";
    "application/zip" = "org.gnome.FileRoller.desktop";
    "image/jpeg" = "org.gnome.Loupe.desktop";
    "image/svg+xml" = "org.gnome.Loupe.desktop";
    "image/png" = "org.gnome.Loupe.desktop";
  };

  services.udev.packages = with pkgs; [
    gnome.gnome-settings-daemon
  ];

  environment.gnome.excludePackages = (with pkgs; [
    epiphany
    gnome-tour
    gnome-console
    orca
    yelp
    gnome-system-monitor
  ]) ++ (with pkgs.gnome; [
    tali # poker game
    iagno # go game
    hitori # sudoku game
    atomix # puzzle game
  ]);
}
