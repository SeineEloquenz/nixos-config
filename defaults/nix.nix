{ inputs, pkgs, lib, ... }:
{
  nix = {
    package = pkgs.lix;

    registry = lib.mkForce {};
    settings = {
      auto-optimise-store = true;
      trusted-users = [ "alexa" ];

      extra-trusted-public-keys = [
        "seineeloquenz.cachix.org-1:OmKY3kSYOO2k8x4ay0NMfA4Qp1hEQu6yHxV+zfTuDxI="
      ];
      narinfo-cache-positive-ttl = 60;
      narinfo-cache-negative-ttl = 60;

      connect-timeout = 5;
      max-silent-time = 90;
    };
    # for nix-direnv, flakes
    extraOptions = ''
      experimental-features = nix-command flakes
    '';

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
