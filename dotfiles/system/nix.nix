{ config
, pkgs
, lib
, inputs
, ... }:

{
  environment.etc."nix/inputs/nixpkgs".source = inputs.nixpkgs.outPath;

  nix = {
    package = pkgs.lix;

    registry.me.flake = inputs.self;
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings.auto-optimise-store = true;
    # for nix-direnv, flakes
    extraOptions = ''
      experimental-features = nix-command flakes
    '';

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
      extra-trusted-public-keys = [
        "seineeloquenz.cachix.org-1:OmKY3kSYOO2k8x4ay0NMfA4Qp1hEQu6yHxV+zfTuDxI="
      ];

      narinfo-cache-positive-ttl = 60;
      narinfo-cache-negative-ttl = 60;

      connect-timeout = 5;
    };
  };

  nixpkgs.config = {
    allowUnfree = true;
    android_sdk.accept_license = true;
  };

  nixpkgs.overlays = [
    inputs.fleet.inputs.colmena.overlay
  ]
  ++ lib.mapAttrsToList (n: v: v) (import ../overlays)
  ++ [
    (import ../pkgs { inherit lib; inputs = inputs; })
  ];
}
