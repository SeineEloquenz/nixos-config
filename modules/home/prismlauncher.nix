{ config, lib, pkgs, ... }:

{

  options.programs.prismlauncher = {
    jdks = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ pkgs.jdk ];
      description = "Which jdks should be added to Prismlaunchers search path";
    };
  };

  config = lib.mkIf config.programs.prismlauncher.enable {
    home.packages = [ (pkgs.prismlauncher.override { jdks = config.programs.prismlauncher.jdks; }) ];
  };
}
