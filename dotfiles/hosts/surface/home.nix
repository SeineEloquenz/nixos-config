{ config
, pkgs
, ...}:
{

  profiles.apps = {
    art = true;
    office = true;
  };

  home.stateVersion = "22.05";
}
