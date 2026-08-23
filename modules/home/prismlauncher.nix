{ config, lib, pkgs, ... }:

with lib;

{

  options.programs.prismlauncher = {
    jdks = mkOption {
      type = with types; listOf package;
      default = [ pkgs.jdk ];
      description = "Which jdks should be added to Prismlaunchers search path";
    };
  };

  config = mkIf config.programs.prismlauncher.enable {
    home.packages = [ (pkgs.prismlauncher.override { jdks = config.programs.prismlauncher.jdks; }) ];
  };
}
