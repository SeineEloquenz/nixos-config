{ server }:

{ lib, config, ... }:
let
  user = config.services.dell-fan-control.user;
in
{
  services.dell-fan-control.enable = true;

  sops.secrets.dell-fan-control = {
    sopsFile = lib.fleet.secretFile "fan-control/${server}";
    format = "binary";
    path = "/etc/fan_control.yaml";
    owner = user;
  };
}
