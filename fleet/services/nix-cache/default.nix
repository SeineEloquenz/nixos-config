{ ... }:
let
  user = "alexa";
in
{
  deployment.keys.cache-sk = {
    name = "cache.sk";
    destDir = "/var";
    keyFile = "/home/${user}/.fleet/secrets/cache.sk";
  };

  services.nix-serve = {
    enable = true;
    openFirewall = true;
    secretKeyFile = "/var/cache.sk";
  };

  nix.gc = {
    automatic = true;
    dates = "monthly";
  };
}
