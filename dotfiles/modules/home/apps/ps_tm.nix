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
  };
}
