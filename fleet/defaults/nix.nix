{ inputs, lib, ... }:
{
  nix = {
    registry = lib.mkForce {};
    settings = {
      auto-optimise-store = true;
      trusted-users = [ "alexa" ];
      download-buffer-size = "1073741824";
      narinfo-cache-positive-ttl = 60;
      narinfo-cache-negative-ttl = 60;

      connect-timeout = 5;
      max-silent-time = 90;
    };
    # for nix-direnv, flakes
    extraOptions = ''
      experimental-features = nix-command flakes ca-derivations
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
