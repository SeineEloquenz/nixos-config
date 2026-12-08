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
    capSysNice = true;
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
    piper
    fate-of-the-galaxy
    gta-fix
    victory
    larp
    exe-sandbox
  ];

  environment.etc = let
    etc = config.environment.etc;
  in {
    "ssl/certs".source = pkgs.runCommand "etc-ssl-certs" {} ''
      mkdir $out
      ln -s ${pkgs.cacert.hashed}/etc/ssl/certs/* $out/
      ln -s ${etc."ssl/certs/ca-bundle.crt".source} $out/ca-bundle.crt
      ln -s ${etc."ssl/certs/ca-certificates.crt".source} $out/ca-certificates.crt
    '';
    "ssl/certs/ca-bundle.crt".enable = false;
    "ssl/certs/ca-certificates.crt".enable = false;
  };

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
