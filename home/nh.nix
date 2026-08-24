{ pkgs, ... }:

{
  home.sessionVariables = {
    NH_OS_FLAKE = "/home/alexa/Projects/nixos-config";
  };

  home.packages = [ pkgs.nh ];
}
