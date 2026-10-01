{ lib, ... }:
{
  nixpkgs.flake.source = lib.mkForce null;

  nix = {
    registry = lib.mkForce {};

    nixPath = [ "nixpkgs=flake:nixpkgs" ];

    settings = {
      trusted-users = [ "alexa" ];
      max-silent-time = 90;
    };

    gc = {
      automatic = true;
      persistent = true;
      dates = "daily";
      options = "--delete-older-than 2d";
    };

    optimise = {
      automatic = true;
      dates = [ "05:30" ];
    };
  };
}
