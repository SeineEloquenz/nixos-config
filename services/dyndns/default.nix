{ config, lib, ... }:
let
  domain = "eloque.nz";

  tokenFile = "${config.networking.hostName}/desec-token";
in
{
  infra.desecTokens.dyndns = {
    records."${domain}_A" = { name = domain; type = "A"; };
    secret = { file = tokenFile; format = "raw"; };
  };

  sops.secrets.desec-token = {
    sopsFile = lib.mine.secretFile tokenFile;
    format = "binary";
  };

  sops.templates."ddns-updater.json" = {
    content = builtins.toJSON {
      settings = [{
        provider = "desec";
        inherit domain;
        token = config.sops.placeholder.desec-token;
        ip_version = "ipv4";
      }];
    };
    restartUnits = [ "ddns-updater.service" ];
  };

  services.ddns-updater = {
    enable = true;
    environment = {
      CONFIG_FILEPATH = "%d/config.json";
      PERIOD = "1m";
      # ns2.desec.org, so the comparison sees deSEC's record and not a cached or Netcup answer
      RESOLVER_ADDRESS = "157.53.224.1:53";
      SERVER_ENABLED = "no";
    };
  };

  systemd.services.ddns-updater.serviceConfig.LoadCredential =
    "config.json:${config.sops.templates."ddns-updater.json".path}";
}
