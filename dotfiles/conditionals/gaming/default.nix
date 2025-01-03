{ config, pkgs, lib, ...}:

{
  imports = lib.mine.importAll ./.;

  services.ratbagd.enable = true;

  environment.sessionVariables = {
    SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
  };

  boot.kernel.sysctl = {
    "vm.max_map_count" = 16777216;
    "net.ipv4.tcp_mtu_probing" = 1;
  };

  programs.gamescope.enable = true;

  environment.systemPackages = with pkgs; [
    scanmem
    piper
  ];

  # CK3 fix
  environment.etc = {
    "ssl/certs/f387163d.0".source = "${pkgs.cacert.unbundled}/etc/ssl/certs/Starfield_Class_2_CA:0.crt";
  };

  # Mirrors edge fix
  networking.hosts = {
    "127.0.0.1" = [ "winter15.gosredirector.ea.com" ];
  };
}
