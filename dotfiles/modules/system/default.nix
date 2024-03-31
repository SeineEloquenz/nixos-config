{ lib, ... }:

{
  imports = [
    ./classes
    ./containers.nix
    ./gaming
    ./graphics
    ./networks.nix
    ./user-icons.nix
  ];
}
