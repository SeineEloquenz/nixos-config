{ config, pkgs, lib, ... }:

{
  programs.steam.enable = true;
  hardware.steam-hardware.enable = true;

  environment.sessionVariables = {
    GDK_SCALE = "1";
  };

  programs.steam = {
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    extraCompatPackages = with pkgs; [ proton-ge-bin ];
    extraPackages = with pkgs; [
      ncurses6
      nspr
      nss
    ];
  };

  environment.systemPackages = [
    # carries the extraPackages above, unlike pkgs.steam-run
    config.programs.steam.package.run
  ];
}
