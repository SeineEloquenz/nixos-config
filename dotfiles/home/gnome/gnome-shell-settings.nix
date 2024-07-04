{ osConfig, config, pkgs, inputs, ... }:

let
  hm = inputs.home-manager.lib.hm;

  touchpadState = if osConfig.deviceClass == "desktop" then "disabled" else "enabled";
in
{
  dconf.settings = {
    "org/gnome/shell" = {
      always-show-log-out = true;
    };

    "org/gnome/shell/app-switcher" = {
      current-workspace-only = true;
    };

    "org/gnome/desktop/interface" = {
      font-antialiasing = "grayscale";
      font-hinting = "full";
      document-font-name = "Montserrat Semi-Bold 10";
      monospace-font-name = "RobotoMono Nerd Font Medium 10";
    };

    "org/gnome/desktop/notifications/application/com-nextcloud-desktopclient-nextcloud" = {
      application-id = "com.nextcloud.desktopclient.nextcloud.desktop";
      enable = false;
    };

    "org/gnome/tweaks" = { show-extensions-notice = false; };

    "org/gnome/desktop/peripherals/touchpad" = {
      natural-scroll = false;
      tap-to-click = true;
      two-finger-scrolling-enabled = true;
      send-events = touchpadState;
    };

    "org/gtk/settings/file-chooser" = {
      sort-directories-first = true;
    };

    "org/gtk/gtk4/settings/file-chooser" = {
      sort-directories-first = true;
    };
  };
  
}
