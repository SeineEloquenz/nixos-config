{ lib, inputs }:
[
  inputs.colmena.overlay
  inputs.navidrome-dl.overlays.default
]
++ lib.mapAttrsToList (name: value: value) (import ./default.nix)
++ [ (import ../pkgs { inherit lib inputs; }) ]
