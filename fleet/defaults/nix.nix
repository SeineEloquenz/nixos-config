{ inputs, ... }:
{
  environment.etc."nix/inputs/nixpkgs".source = inputs.nixpkgs.outPath;

  nix = {
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings.auto-optimise-store = true;
    settings.trusted-users = [ "alexa" ];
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
      options = "--delete-older-than 1d";
    };

    optimise = {
      automatic = true;
      dates = [ "05:30" ];
    };
  };
}
