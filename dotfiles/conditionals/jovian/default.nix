{ config, pkgs, lib, ...}:

{
  imports = lib.mine.importAll ./.;
}
