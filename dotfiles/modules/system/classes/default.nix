{ lib, ... }:

{
  imports = [
    ./mobile.nix
    ./desktop.nix
  ];

  options.deviceClass = lib.mkOption {
    type = lib.types.enum [ "desktop" "mobile" ];
    description = "The type of device this device is.";
    default = "desktop";
  };
}
