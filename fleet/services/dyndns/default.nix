{ lib, ... }:
let
  configName = "dyndns.php";
  configDir = "/var/lib/dyndns-nc";
in
{
  deployment.keys.dyndns-nc = {
    name = configName;
    destDir = configDir;
    keyCommand = lib.fleet.mkKey "dyndns.php";
  };

  services.dyndns-nc = {
    enable = true;
    configPath = "${configDir}/${configName}";
    frequency = "*-*-* *:00/5:00";
  };
}
