{ config, pkgs, ...}:{
  imports = [
    ./mangohud.nix
    ./wine.nix
    ./lutris.nix
    ./steam.nix
    ./star-citizen.nix
  ];
  environment.variables = {
    SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
  };

  boot.kernel.sysctl = {
    "vm.max_map_count" = 16777216;
  };

  environment.systemPackages = with pkgs; [
    scanmem
    gamescope
  ];
}
