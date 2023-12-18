{ config, pkgs, lib, ...}:

let

  cfg = config.profiles.gaming;

in
{
  imports = [
    ./wine.nix
    ./steam.nix
  ];

  options.profiles.gaming = with lib; mkOption {
    type = with types; listOf str;
    default = [];
    description = "Gaming profiles to install";
  };

  config = with lib; mkIf (length config.profiles.gaming != 0) {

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
