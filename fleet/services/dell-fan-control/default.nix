{ server }:

{ lib, config, ... }:
let
  user = config.services.dell-fan-control.user;
in
{
  services.dell-fan-control.enable = true;

  deployment.keys.dell-fan-control = {
    name = "fan_control.yaml";
    destDir = "/etc";
    user = user;
    keyFile = lib.fleet.mkKeyFile "fan-control/${server}";
  };
}
