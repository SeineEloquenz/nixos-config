{ pkgs, ... }:
{
  nix = {
    package = pkgs.lix;

    settings = {
      auto-optimise-store = true;

      extra-trusted-public-keys = [
        "seineeloquenz.cachix.org-1:OmKY3kSYOO2k8x4ay0NMfA4Qp1hEQu6yHxV+zfTuDxI="
      ];
      narinfo-cache-positive-ttl = 60;
      narinfo-cache-negative-ttl = 60;
      connect-timeout = 5;
    };

    extraOptions = ''
      experimental-features = nix-command flakes
    '';

    gc = {
      automatic = true;
      persistent = true;
      dates = "daily";
      options = "--delete-older-than 2d";
    };
  };
}
