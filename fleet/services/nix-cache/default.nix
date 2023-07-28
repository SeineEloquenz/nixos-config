{ lib, ... }:
{
  deployment.keys.cache-sk = {
    name = "cache.sk";
    destDir = "/var";
    keyFile = lib.fleet.mkKeyFile "cache.sk";
  };

  services.nix-serve = {
    enable = true;
    openFirewall = true;
    secretKeyFile = "/var/cache.sk";
  };

  nix.gc = {
    automatic = true;
    dates = lib.mkForce "monthly";
  };
}
