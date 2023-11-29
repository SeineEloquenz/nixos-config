{ config, pkgs, lib, inputs, ... }:

{
  config = lib.mkIf (config.system.graphics.vendor == "amd") {
    environment.systemPackages = with pkgs; [
      radeontop
    ];
  };
}
