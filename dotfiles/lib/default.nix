{ lib }:
rec {
  mkSetting = default: lib.mkOption {
    type = lib.types.bool;
    default = default;
  };
}
