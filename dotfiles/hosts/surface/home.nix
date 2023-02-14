{ config
, pkgs
, ...}:
{
  imports = [
    ../../home/apps/office.nix
  ];

  home.stateVersion = "22.05";
}
