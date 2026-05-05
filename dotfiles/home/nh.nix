{ pkgs, ... }:

{
  home.sessionVariables = {
    NH_OS_FLAKE = "/home/alexa/.dotfiles";
  };

  home.packages = [ pkgs.nh ];
}
