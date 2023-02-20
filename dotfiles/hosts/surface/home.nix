{ config
, pkgs
, ...}:
{
  imports = [
    ../../home/apps/office.nix
    ../../home/idrac.nix
  ];

  home.stateVersion = "22.05";
}
