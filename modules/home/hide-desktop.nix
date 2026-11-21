{ config, lib, ... }:
let

  makeEntries = names: lib.listToAttrs (map (name: { inherit name; value = { inherit name; noDisplay = true; }; }) names);

in
{
  options.xdg.hideDesktop = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
  };

  config = {
    xdg.desktopEntries = makeEntries config.xdg.hideDesktop;
  };
}
