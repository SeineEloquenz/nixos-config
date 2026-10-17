{ config, lib, pkgs, ... }:

{
  sops.secrets.ntfy-env = {
    sopsFile = lib.mine.secretFile "heap/ntfy-env";
    format = "binary";
  };

  systemd.services.filmpalast-watch = {
    description = "Notify about bookable English IMAX Dune: Part Three showings at Filmpalast";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    environment = {
      FILMPALAST_MATCH = "Dune: Part Three";
      FILMPALAST_ATTRIBUTE = "imax";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe pkgs.python3} ${./filmpalast-watch.py}";
      EnvironmentFile = config.sops.secrets.ntfy-env.path;
      DynamicUser = true;
      StateDirectory = "filmpalast-watch";
    };
  };

  systemd.timers.filmpalast-watch = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*:0/30";
      RandomizedDelaySec = "5m";
      Persistent = true;
    };
  };
}
