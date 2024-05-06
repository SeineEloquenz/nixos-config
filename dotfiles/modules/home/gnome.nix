{ config, lib, pkgs, ... }:

let

  mkAutoStart = pkg: {
    name = "autostart/" + pkg.pname + ".desktop";
    value = if pkg ? desktopItem then {
      # Application has a desktopItem entry. 
      # Assume that it was made with makeDesktopEntry, which exposes a
      # text attribute with the contents of the .desktop file
      text = pkg.desktopItem.text;
    } else if pkg.pname == "nextcloud-client" then {
      source = (pkg + "/share/applications/com.nextcloud.desktopclient.nextcloud.desktop");
    } else {
      # Application does *not* have a desktopItem entry. Try to find a
      # matching .desktop name in /share/apaplications
      source = (pkg + "/share/applications/" + pkg.pname + ".desktop");
    };
  };

in
{
  options.gnome.autostart = with lib; mkOption {
    type = types.listOf types.package;
    default = [];
  };

  config = {
    xdg.configFile = builtins.listToAttrs (map mkAutoStart config.gnome.autostart);
  };
}
