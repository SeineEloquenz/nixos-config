{ config, pkgs, ... }:

{
  xdg.portal.enable = true;
  xdg.portal.xdgOpenUsePortal = true;
  environment.sessionVariables = rec {
    # XDG variables
    XDG_CACHE_HOME  = "\$HOME/.cache";
    XDG_CONFIG_HOME = "\$HOME/.config";
    XDG_BIN_HOME    = "\$HOME/.local/bin";
    XDG_DATA_HOME   = "\$HOME/.local/share";

    PATH = [ 
      "\$XDG_BIN_HOME"
    ];
  };

  xdg.mime.removedAssociations."inode/directory" = "codium.desktop";
}
