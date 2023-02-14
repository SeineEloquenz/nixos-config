{ config, pkgs, lib, ... }:

let

  cfg = config.programs.texlive;

in {

  config = lib.mkIf cfg.enable {

    programs.vscode = {

      userSettings = (if config.programs.vscode.enable then {
        "latex-workshop.latex.outDir" = "%DIR%/out";
      } else {});

      extensions = (if config.programs.vscode.enable then [
        pkgs.vscode-extensions.james-yu.latex-workshop
      ] else []);
    };
  };
}
