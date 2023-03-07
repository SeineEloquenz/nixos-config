{ config, pkgs, lib, mylib, ...}:

let

  cfg = config.profiles.gaming;

in
{
  imports = [
    ./wine.nix
    ./steam.nix
  ];

  options.profiles.gaming = with mylib; {
    enable = mkSetting false;
    wine = mkSetting false;
    steam = mkSetting false;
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
