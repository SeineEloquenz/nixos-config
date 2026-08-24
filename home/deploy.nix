{ pkgs, ... }:

{
  home.sessionVariables = {
    DEPLOY_FLAKE = "/home/alexa/Projects/nixos-config";
  };

  home.packages = [ (pkgs.callPackage ../tools/deploy.nix { }) ];
}
