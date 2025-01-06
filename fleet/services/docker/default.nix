{ lib
, pkgs
, ... }:

{
  users.users.alexa.extraGroups = [ "docker" ];

  environment.systemPackages = [ pkgs.git ];

  virtualisation.docker = {
    enable = true;

    autoPrune = {
      enable = true;
      dates = "daily";
      flags = [ "--all" ];
    };
  };
}
