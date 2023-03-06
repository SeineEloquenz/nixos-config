{ config, pkgs, lib, ...}:

let

  cfg = config.profiles.gaming;

  mkSetting = lib.mkOption {
    type = lib.types.bool;
    default = false;
  };

in
{
  imports = [
    ./wine.nix
    ./steam.nix
  ];

  options.profiles.gaming = {
    enable = mkSetting;
    wine = mkSetting;
    steam = mkSetting;
  };

  config = lib.mkIf cfg.enable {

    environment.variables = {
      SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
    };

    boot.kernel.sysctl = {
      "vm.max_map_count" = 16777216;
    };

    # Star Citizen EAC workaround
    networking.extraHosts = ''
      127.0.0.1 modules-cdn.eac-prod.on.epicgames.com
    '';

    environment.systemPackages = with pkgs; [
      scanmem
      gamescope
      lutris
    ];
  };
}
