{ config, pkgs, inputs, ... }:
{
  nix = {
    registry.me.flake = inputs.self;
    settings.auto-optimise-store = true;
    package = pkgs.nixUnstable;
    # for nix-direnv, flakes
    extraOptions = ''
      experimental-features = nix-command flakes ca-derivations
    '';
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
