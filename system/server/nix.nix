{ lib, ... }:
{
  nix = {
    registry = lib.mkForce {};

    settings = {
      trusted-users = [ "alexa" ];
      max-silent-time = 90;
    };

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
