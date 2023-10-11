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

    home.sessionVariables = {
      JAVA_SPHINX_ACCESS_TOKEN = "FiFPm_LmVtH3aqWvUsrF";
    };
  };
}
