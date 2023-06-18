{ config, pkgs, lib, ...}:

let

  cfg = config.profiles.gaming;

in
{
  imports = [
    ./wine.nix
    ./steam.nix
  ];

  options.profiles.gaming = with lib.mine; {
    enable = mkSetting false;
    wine = mkSetting false;
    steam = mkSetting false;
  };

  config = lib.mkIf cfg.enable {

    environment.sessionVariables = {
      SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
    };

    boot.kernel.sysctl = {
      "vm.max_map_count" = 16777216;
      "net.ipv4.tcp_mtu_probing" = 1;
    };

    environment.systemPackages = with pkgs; [
      scanmem
      gamescope
      lutris
    ];
  };
}
