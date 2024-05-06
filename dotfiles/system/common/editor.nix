{ config, pkgs, inputs, ... }:

{
  environment.sessionVariables = {
    EDITOR = "nano";
  };
  programs.nano.enable = true;
  programs.nano.syntaxHighlight = true;
}
