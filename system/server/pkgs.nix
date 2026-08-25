{ pkgs, ... }:

{
  system.disableInstallerTools = true;

  environment.defaultPackages = [];

  environment.systemPackages = with pkgs; [
    parted
    rsync
  ];
}
