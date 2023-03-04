{ config, pkgs, inputs, ... }:

let
  hm = inputs.home-manager.lib.hm;
in
{
  dconf.settings = {
    "org/gnome/shell" = {
      always-show-log-out = true;
    };

    "org/gnome/shell/app-switcher" = {
      current-workspace-only = true;
    };

    "org/gnome/terminal/legacy" = {
      menu-accelerator-enabled = false;
      new-terminal-mode = "tab";
    };

    "org/gnome/terminal/legacy/keybindings" = {
      move-tab-left = "<Primary><Shift>Left";
      move-tab-right = "<Primary><Shift>Right";
      next-tab = "<Shift>Right";
      prev-tab = "<Shift>Left";
    };

    "org/gnome/terminal/legacy/profiles:/:b1dcc9dd-5262-4d8d-a863-c897e6d979b9" = {
      audible-bell = false;
      backspace-binding = "auto";
      delete-binding = "auto";  
      font = "RobotoMono Nerd Font Mono 10";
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

    "org/gnome/desktop/wm/keybindings" = {
      close = [ "<Super>q" ];
      panel-run-dialog = [ "<Super>d" ];
      switch-applications = [];
      switch-applications-backward = [];
      switch-windows = [ "<Alt>Tab" ];
      switch-windows-backward = [ "<Shift><Alt>Tab" ];
    };

    "org/gnome/shell/tweaks" = { show-extensions-notice = false; };

    "org/gnome/desktop/peripherals/touchpad" = {
      natural-scroll = false;
      two-finger-scrolling-enabled = true;
    };

    "org/gtk/settings/file-chooser" = {
      sort-directories-first = true;
    };

    "org/gtk/gtk4/settings/file-chooser" = {
      sort-directories-first = true;
    };

    "org/gnome/GWeather4" = {
      temperature-unit = "centigrade";
    };

    "org/gnome/evince" = {
      page-cache-size = hm.gvariant.mkUint32 1000;
    };
  };
  
}
