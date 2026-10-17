{ config, lib, pkgs, ... }:

{
  sops.secrets.ntfy-env = {
    sopsFile = lib.mine.secretFile "heap/ntfy-env";
    format = "binary";
  };

  systemd.services.restock-watch = {
    description = "Notify when estradiol enanthate is back in stock at AstroVials, Serapharma or Symphony Labs";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    environment.RESTOCK_MATCH = "estradiol enanthate";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe pkgs.python3} ${./restock-watch.py}";
      EnvironmentFile = config.sops.secrets.ntfy-env.path;
      DynamicUser = true;
      StateDirectory = "restock-watch";
    };
  };

  systemd.timers.restock-watch = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*:0/10";
      RandomizedDelaySec = "2m";
      Persistent = true;
    };
  };
}
