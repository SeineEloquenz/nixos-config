{ lib, ... }:

{
  imports = [
    ./classes
    ./containers.nix
    ./cross-compile.nix
    ./gaming
    ./graphics
    ./networks.nix
    ./user-icons.nix
  ];
}
