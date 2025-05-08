{ config, pkgs, lib, ... }:

{
  programs.steam.enable = true;
  hardware.steam-hardware.enable = true;

  environment.sessionVariables = {
    GDK_SCALE = "1";
  };

  programs.steam = {
    extest.enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    extraCompatPackages = with pkgs; [ proton-ge-bin ];
  };

  environment.systemPackages = with pkgs; [
    steam-run-native
  ];
}
