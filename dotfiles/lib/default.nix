{ lib, ... }:
{
  mkSetting = default: mkOption {
    type = lib.types.bool;
    default = default;
  };
}
