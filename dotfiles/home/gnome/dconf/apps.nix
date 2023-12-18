{ config, pkgs, inputs, ... }:

let
  hm = inputs.home-manager.lib.hm;
in
{
  dconf.settings = {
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

    "org/gnome/TextEditor" = {
      highlight-current-line = true;
      show-map = true;
      restore-session = false;
    };

    "org/gnome/GWeather4" = {
      temperature-unit = "centigrade";
    };

    "org/gnome/evince" = {
      page-cache-size = hm.gvariant.mkUint32 1000;
    };
  };
  
}
