{ pkgs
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
}
