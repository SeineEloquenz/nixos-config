{ config, lib, ... }:
{
  options.services.dyndns.records = lib.mkOption {
    type = lib.types.listOf (lib.types.submodule {
      options = {
        domain = lib.mkOption { type = lib.types.str; };
        subname = lib.mkOption { type = lib.types.str; default = ""; };
        type = lib.mkOption { type = lib.types.enum [ "A" "AAAA" ]; };
      };
    });
    description = "deSEC records this host keeps pointed at its public address.";
  };

  config = {
    services.dyndns.records = [ { domain = "eloque.nz"; type = "A"; } ];

    sops.secrets.desec-token = {
      sopsFile = lib.mine.secretFile "${config.networking.hostName}/desec-token";
      format = "binary";
    };

    sops.templates."ddns-updater.json" = {
      content = builtins.toJSON {
        settings = map (r: {
          provider = "desec";
          inherit (r) domain;
          token = config.sops.placeholder.desec-token;
          ip_version = { A = "ipv4"; AAAA = "ipv6"; }.${r.type};
        } // lib.optionalAttrs (r.subname != "") { host = r.subname; }) config.services.dyndns.records;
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
  };
}
