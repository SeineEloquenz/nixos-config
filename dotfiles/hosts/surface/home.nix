{ config
, pkgs
, ...}:
{
  imports = [
    ./scaling.nix
    ../../home/apps/office.nix
    ../../home/idrac.nix
  ];

  home.stateVersion = "22.05";
}
