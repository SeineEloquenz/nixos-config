{ config, lib, ... }:
let

  makeEntries = names: lib.listToAttrs (map (name: { inherit name; value = { inherit name; noDisplay = true; }; }) names);

in
{
  options.xdg.hideDesktop = with lib; mkOption {
    type = types.listOf types.str;
    default = [];
  };

  config = {
    xdg.desktopEntries = makeEntries config.xdg.hideDesktop;
  };
}
