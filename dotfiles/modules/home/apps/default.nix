{ config, pkgs, lib, ...}:

{
  imports = [
    ./art.nix
    ./dev.nix
    ./office.nix
    ./texlive.nix
  ];

  options.profiles.apps = with lib.mine; {
    dev = mkSetting false;
    office = mkSetting false;
    texlive = mkSetting false;
  };
}
