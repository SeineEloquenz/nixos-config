{ config, lib, pkgs, ... }:
{
  config = lib.mkIf config.profiles.apps.office {
    home.packages = with pkgs; [
      abiword
      gnumeric
      pdfarranger
      xournalpp
    ];
  };
}
