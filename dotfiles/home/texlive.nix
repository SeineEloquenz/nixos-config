{ pkgs
, ... }:
{
  programs.vscodium.profiles.default = {

    userSettings = {
      "latex-workshop.latex.outDir" = "%DIR%/out";
      "latex-workshop.intellisense.citation.backend" = "biblatex";
    };

    extensions = with pkgs; [
      vscode-extensions.james-yu.latex-workshop
      vscode-extensions.valentjn.vscode-ltex
    ];
  };
}
