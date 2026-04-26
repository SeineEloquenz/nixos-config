{ config
, pkgs
, lib
, inputs
, ... }:

{
  environment.etc."nix/inputs/nixpkgs".source = inputs.nixpkgs.outPath;

  nix = {
    registry.me.flake = inputs.self;
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings.auto-optimise-store = true;
    settings.download-buffer-size = "1073741824";
    # for nix-direnv, flakes
    extraOptions = ''
      experimental-features = nix-command flakes ca-derivations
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

        narinfo-cache-positive-ttl = 60;
        narinfo-cache-negative-ttl = 60;

        connect-timeout = 5;
        max-silent-time = 240;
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
