{ pkgs
, ... }:

{
  android = pkgs.mkShell {
    buildInputs = with pkgs; [ android-studio ];
  };

  idea = pkgs.mkShell {
    buildInputs = with pkgs; [ maven jetbrains.idea-ultimate ];
  };
}
