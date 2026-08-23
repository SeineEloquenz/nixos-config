{ lib, ... }:
let
  configName = "dyndns.php";
  configDir = "/var/lib/dyndns-nc";
in
{
  sops.secrets.dyndns-nc = {
    sopsFile = lib.fleet.secretFile "dyndns/dyndns.php";
    format = "binary";
    path = "${configDir}/${configName}";
  };

  services.dyndns-nc = {
    enable = true;
    configPath = "${configDir}/${configName}";
    frequency = "*-*-* *:00/5:00";
  };
}
