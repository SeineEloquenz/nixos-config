{ config, pkgs, inputs, ... }:

let
  hm = inputs.home-manager.lib.hm;
in
{
  dconf.settings = {
    "org/gnome/TextEditor" = {
      highlight-current-line = true;
      show-map = true;
      restore-session = false;
    };

    "org/gnome/GWeather4" = {
      temperature-unit = "centigrade";
    };

    "org/gnome/papers" = {
      page-cache-size = hm.gvariant.mkUint32 1000;
    };
  };
  
}
