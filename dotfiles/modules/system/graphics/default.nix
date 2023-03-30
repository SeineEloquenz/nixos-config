{ config, lib, ... }:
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

  imports = [
    ./amd.nix
    ./nvidia.nix
  ];

  config = {
    hardware.opengl.enable = true;
    hardware.opengl.driSupport32Bit = config.system.graphics.multilib;
  };

}
