{ inputs, lib, ... }:
{
  nix = {
    registry = lib.mkForce {};
    settings.auto-optimise-store = true;
    settings.trusted-users = [ "alexa" ];
    settings.download-buffer-size = "1073741824";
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
