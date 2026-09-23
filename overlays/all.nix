{ lib, inputs }:
[
  inputs.colmena.overlays.default
  inputs.navidrome-dl.overlays.default
]
++ lib.mapAttrsToList (name: value: value) (import ./default.nix)
++ [ (import ../pkgs { inherit lib inputs; }) ]
