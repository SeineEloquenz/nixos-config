{ config, lib, pkgs, ... }:
{
  config = with lib; mkIf (elem "texlive" config.profiles.apps) {
    programs.texlive = {
      enable = true;
      extraPackages = tpkgs: {
        inherit (tpkgs) scheme-full;
        juso-motion-template.pkgs = [ pkgs.juso-motion-template ];
      };
    };

    programs.vscode = if (elem "dev" config.profiles.apps) then {

      userSettings = {
        "latex-workshop.latex.outDir" = "%DIR%/out";
        "latex-workshop.intellisense.citation.backend" = "biblatex";
      };

      extensions = with pkgs; [
        vscode-extensions.james-yu.latex-workshop
        vscode-extensions.valentjn.vscode-ltex
      ];
    } else {};
  };
}
