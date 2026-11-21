{ config
, pkgs
, lib
, inputs
, ... }:

{
  options.system.graphics = {
    vendor = lib.mkOption {
      type = with lib.types; nullOr (enum [ "amd" "nvidia" ]);
      default = null;
      description = ''
        Which graphics configuration to load.
      '';
    };

    multilib = lib.mkOption {
      type = lib.types.bool;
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
        # open kernel modules need Turing (RTX 20xx / GTX 16xx) or newer
        open = lib.mkDefault true;
        modesetting.enable = true;
        nvidiaPersistenced = true;
      };

      hardware.nvidia-container-toolkit.enable = config.virtualisation.docker.enable || config.virtualisation.podman.enable;
    })
  ];
}
