{ lib, ... }:
let
  configName = "dyndns.php";
  configDir = "/var/lib/dyndns-nc";
in
{
  deployment.keys.dyndns-nc = {
    name = configName;
    destDir = configDir;
    keyFile = lib.fleet.mkKeyFile "dyndns.php";
  };

  services.dyndns-nc = {
    enable = true;
    configPath = "${configDir}/${configName}";
    frequency = "*-*-* *:00/5:00";
  };
}
