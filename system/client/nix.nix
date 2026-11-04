{ inputs, ... }:
{
  environment.etc."nix/inputs/nixpkgs".source = inputs.nixpkgs.outPath;

  nix = {
    registry.me.flake = inputs.self;
    registry.nixpkgs.flake = inputs.nixpkgs;

    nixPath = [ "nixpkgs=/etc/nix/inputs/nixpkgs" ];

    optimise = {
      automatic = true;
      dates = [ "daily" ];
    };

    settings = {
      trusted-substituters = [
        "https://cache.i.eloque.nz:8501"
      ];
    };
  };
}
