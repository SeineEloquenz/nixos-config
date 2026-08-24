{ lib, inputs, ... }:
{
  nixpkgs.config = {
    allowUnfree = true;
    android_sdk.accept_license = true;
  };

  nixpkgs.overlays = import ../../overlays/all.nix { inherit lib inputs; };
}
