{ lib, ... }:

{
  imports = [
    ./classes
    ./containers.nix
    ./graphics
    ./networks.nix
    ./user-icons.nix
  ];
}
