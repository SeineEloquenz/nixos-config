{ lib
, pkgs
, ... }:

{
  virtualisation.docker = {
    enable = true;

    autoPrune = {
      enable = true;
      dates = "daily";
      flags = [ "--all" ];
    };
  };
}
