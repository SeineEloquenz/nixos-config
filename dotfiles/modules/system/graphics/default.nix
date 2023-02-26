{ config, lib, ... }:
{

  options.system.graphics = with lib; {
    amd = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to load AMD graphics configuration.
        Mutually exclusive with NVIDIA.
      '';
    };

    nvidia = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to load NVIDIA graphics configuration.
        Mutually exclusive with AMD.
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

  imports = [
    ./amd.nix
    ./nvidia.nix
  ];

  config = {
    hardware.opengl.enable = true;
    hardware.opengl.driSupport32Bit = config.system.graphics.multilib;

  };

}
