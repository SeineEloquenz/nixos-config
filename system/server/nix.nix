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

    optimise = {
      automatic = true;
      dates = [ "05:30" ];
    };
  };
}
