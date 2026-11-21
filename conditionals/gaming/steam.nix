{ config, pkgs, lib, ... }:

{
  programs.steam.enable = true;

  programs.steam = {
    package = pkgs.steam.override { extraEnv.GDK_SCALE = "1"; };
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
