{ lib, ... }:
{
  nix = {
    registry = lib.mkForce {};

    settings = {
      trusted-users = [ "alexa" ];
      max-silent-time = 90;
    };

    optimise = {
      automatic = true;
      dates = [ "05:30" ];
    };
  };
}
