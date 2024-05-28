{ pkgs
, ... }:
{
  programs.texlive = {
    enable = true;
    extraPackages = tpkgs: {
      inherit (tpkgs) scheme-full;
      juso-motion-template.pkgs = [ pkgs.juso-motion-template ];
    };
  };

  home.packages = with pkgs; [ hieroglyphic ];

  programs.vscode = {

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
