{ pkgs, lib, inputs, ... }:
{
  environment.etc."nix/inputs/nixpkgs".source = inputs.nixpkgs.outPath;

  nix = {
    registry.me.flake = inputs.self;
    registry.nixpkgs.flake = inputs.nixpkgs;

    nixPath = [ "nixpkgs=/etc/nix/inputs/nixpkgs" ];

    gc = {
      automatic = true;
      persistent = true;
      dates = "daily";
      options = "--delete-older-than 3d";
    };

    optimise = {
      automatic = true;
      dates = [ "daily" ];
    };

    settings = {
      trusted-substituters = [
        "http://nix-cache.i.eloque.nz"
      ];
      extra-substituters = [
        "https://seineeloquenz.cachix.org"
      ];
    };
  };

  nixpkgs.config = {
    allowUnfree = true;
    android_sdk.accept_license = true;
  };

  nixpkgs.overlays = [
    inputs.colmena.overlay
  ]
  ++ lib.mapAttrsToList (n: v: v) (import ../../overlays)
  ++ [
    (import ../../pkgs { inherit lib; inputs = inputs; })
  ];
}
