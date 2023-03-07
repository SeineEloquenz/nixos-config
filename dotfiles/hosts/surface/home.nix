{ config
, pkgs
, ...}:
{

  profiles.apps = {
    art = true;
  };

  home.stateVersion = "22.05";
}
