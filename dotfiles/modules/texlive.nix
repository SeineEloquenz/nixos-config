{ config, pkgs, lib, ... }:

let

  cfg = config.programs.texlive;

  mytexlive = with pkgs; (texlive.combine {
    inherit (texlive) scheme-full;
    customPackages.pkgs =  cfg.extraTexPackages;
  });

in {

  options.programs.texlive = with lib; {
    enable = mkOption {
      type = types.bool;
      default = false;
    };
    user = mkOption {
      type = types.str;
    };
    extraTexPackages = mkOption {
      type = with types; listOf package;
      default = [];
    };
  };

  config = lib.mkIf cfg.enable {

    home-manager.users.${cfg.user} = {

      home.packages = [ mytexlive ];

      programs.vscode = {

        userSettings = (if config.home-manager.users.${cfg.user}.programs.vscode.enable then {
          "latex-workshop.latex.outDir" = "%DIR%/out";
        } else {});

        extensions = (if config.home-manager.users.${cfg.user}.programs.vscode.enable then [
          pkgs.vscode-extensions.james-yu.latex-workshop
        ] else []);
      };
    };
  };
}
