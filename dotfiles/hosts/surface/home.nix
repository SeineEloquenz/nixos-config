{ config
, pkgs
, ...}:
{
  imports = [
    ../../home/idrac.nix
  ];

  profiles.apps = {
    art = true;
  };

  home.stateVersion = "22.05";
}
