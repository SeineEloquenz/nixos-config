{ pkgs, ... }:

{
  home.packages = [
    pkgs.claude-code
  ];

  programs.vscodium.profiles.default = {
    extensions = with pkgs.vscode-extensions; [ anthropic.claude-code ];

    userSettings = {
      "claudeCode.preferredLocation" = "panel";
    };
  };
}
