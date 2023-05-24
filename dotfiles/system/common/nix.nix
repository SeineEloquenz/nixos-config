{ config, pkgs, inputs, ... }:
{
  environment.etc."nix/inputs/nixpkgs".source = inputs.nixpkgs.outPath;

  nix = {
    registry.me.flake = inputs.self;
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings.auto-optimise-store = true;
    package = pkgs.nixUnstable;
    # for nix-direnv, flakes
    extraOptions = ''
      experimental-features = nix-command flakes ca-derivations
    '';

    nixPath = [ "nixpkgs=/etc/nix/inputs/nixpkgs" ];

    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 3d";
    };

    optimise = {
      automatic = true;
      dates = [ "daily" ];
    };

    settings = {
      trusted-substituters = [
        "http://nix-cache.internal.mondcarion.group:5000"
      ];
      trusted-public-keys = [
        "mcg-cache:3LM/byAOLl7mi6Dj78jpbbf6ZqK3C/S6II84fI2zM58="
      ];
    };
  };
}
