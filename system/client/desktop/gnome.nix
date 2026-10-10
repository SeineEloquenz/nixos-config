{ config
, pkgs
, ... }:

{
  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Enable gnome keyring in pam
  security.pam.services.gdm.enableGnomeKeyring = true;

  services.gnome.rygel.enable = false;

  # registers the D-Bus service and user unit, not just the package
  programs.gnome-terminal.enable = true;

  environment.systemPackages = with pkgs; [
    # Gnome Software
    gnome-tweaks
    gnome-sound-recorder
    gnome-firmware
    # Third Party software
    resources
  ];

  # the gnome-session portal config only applies with XDG_CURRENT_DESKTOP=GNOME
  xdg.portal.config.common.default = [ "gnome" ];
  xdg.mime.defaultApplications = {
    "application/pdf" = "org.gnome.Papers.desktop";
    "application/x-wine-extension-ini" = "org.gnome.TextEditor.desktop";
    "application/zip" = "org.gnome.FileRoller.desktop";
    "image/jpeg" = "org.gnome.Loupe.desktop";
    "image/svg+xml" = "org.gnome.Loupe.desktop";
    "image/png" = "org.gnome.Loupe.desktop";
  };

  environment.gnome.excludePackages = (with pkgs; [
    epiphany
    gnome-tour
    gnome-console
    orca
    yelp
    gnome-system-monitor
    tali # poker game
    iagno # go game
    hitori # sudoku game
    atomix # puzzle game
  ]);
}
