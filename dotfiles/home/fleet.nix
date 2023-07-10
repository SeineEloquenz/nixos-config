{ pkgs, config, ... }:
{
  sops.secrets.fleet = {
    sopsFile = ./../secrets/fleet;
    format = "binary";
  };

  home.packages = [ pkgs.colmena ];
}
