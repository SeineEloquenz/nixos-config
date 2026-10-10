{ config, lib, ... }:

{
  config = lib.mkIf config.virtualisation.docker.enable {
    virtualisation.docker = {
      autoPrune = {
        enable = true;
        dates = "daily";
        flags = [ "--all" ];
      };
    };
  };
}
