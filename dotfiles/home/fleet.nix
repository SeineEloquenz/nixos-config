{ config, ... }:
{
  sops.secrets.fleet = {
    sopsFile = ./../secrets/fleet;
    format = "binary";
  };
}
