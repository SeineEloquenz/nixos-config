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

  programs.gamescope = {
    enable = true;
# Broken with steam until https://github.com/NixOS/nixpkgs/issues/351516 is fixed
#    capSysNice = true;
    args = [ "--backend sdl" ];
  };

# Workaround for broken capSysNice
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
    extraRules = [
      {
        "name" = "gamescope";
        "nice" = -20;
      }
    ];
  };

  environment.systemPackages = with pkgs; [
    scanmem
    piper
  ];

  environment.etc = let
    hashed = "${pkgs.cacert.hashed}/etc/ssl/certs";
  in lib.mapAttrs' (name: _: {
    name = "ssl/certs/${name}";
    value = {
      source = "${hashed}/${name}";
    };
  }) (builtins.readDir hashed);

  networking.hosts = {
    "127.0.0.1" = [
      # Mirror's Edge Fix
      "winter15.gosredirector.ea.com"
      # GTA Online Workaround https://www.protondb.com/app/271590#aCf-tZRcvv
      "paradise-s1.battleye.com"
      "paradiseenhanced-s1.battleye.com"
      "test-s1.battleye.com"
      "testenhanced-s1.battleye.com"
    ];
  };
}
