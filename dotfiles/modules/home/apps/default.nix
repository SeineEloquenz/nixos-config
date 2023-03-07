{ config, pkgs, lib, ...}:

let

  mkSetting = lib.mkOption {
    type = lib.types.bool;
    default = false;
  };

in
{
  imports = [
    ./art.nix
    ./dev.nix
    ./office.nix
    ./texlive.nix
  ];

  options.profiles.apps = {
    art = mkSetting;
    dev = mkSetting;
    office = mkSetting;
    texlive = mkSetting;
  };
}
