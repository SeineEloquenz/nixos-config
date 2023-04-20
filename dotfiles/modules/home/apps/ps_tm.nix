{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.profiles.apps.dev {
    programs.git = {
      extraConfig = {
        url = {
          "git@git.scc.kit.edu:" = {
            insteadOf = "https://git.scc.kit.edu/";
          };
        };
      };
    };

    programs.ssh = {
      matchBlocks = {
        "mixlab" = {
          identityFile = "~/.ssh/keys/ps_tm";
          user = "linder";
          hostname = "i63mixlab.tm.kit.edu";
        };
      };
    };
  };
}
