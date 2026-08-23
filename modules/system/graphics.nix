{ config
, pkgs
, lib
, inputs
, ... }:

{
  options.system.graphics = with lib; {
    vendor = mkOption {
      type = with lib.types; nullOr (enum [ "amd" "nvidia" ]);
      default = null;
      description = ''
        Which graphics configuration to load.
      '';
    };

    multilib = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Whether to enable 32bit support.
      '';
    };
  };

  config = lib.mkMerge [
    (lib.mkIf (config.system.graphics.vendor != null) {
      hardware.graphics.enable = true;
      hardware.graphics.enable32Bit = config.system.graphics.multilib;
    })
    (lib.mkIf (config.system.graphics.vendor == "amd") {
      environment.systemPackages = with pkgs; [
        radeontop
      ];
    })
    (lib.mkIf (config.system.graphics.vendor == "nvidia") {
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.nvidia = {
        modesetting.enable = true;
        nvidiaPersistenced = true;
      };

      virtualisation.docker.enableNvidia = true;
    })
  ];
}
