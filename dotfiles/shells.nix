{ pkgs
, system
, inputs
, ... }:

{
  android = pkgs.mkShell {
    buildInputs = with pkgs; [ android-studio ];
  };

  java = pkgs.mkShell {
    buildInputs = with pkgs; [ maven jetbrains.idea-ultimate ];
  };

  rust = pkgs.mkShell {
    buildInputs = with pkgs; [ cargo rustc ];
  };

  texlive = pkgs.mkShell {
    buildInputs = with pkgs; [
      hieroglyphic
      (texlive.combine {
        inherit (texlive) scheme-full;
        customPackages.pkgs = [ inputs.juso-motion-template.packages.${system}.default ];
      })
    ];
  };
}
