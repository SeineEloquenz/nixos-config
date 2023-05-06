{ config, lib, pkgs, ... }:
{
  config = lib.mkIf config.profiles.apps.texlive {
    programs.texlive = {
      enable = true;
      extraPackages = tpkgs: {
        inherit (tpkgs) scheme-full;
        juso-motion-template.pkgs = [ pkgs.juso-motion-template ];
      };
    };

    programs.vscode = if config.profiles.apps.dev then {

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
