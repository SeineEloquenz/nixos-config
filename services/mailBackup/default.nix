{ mailDomain
, ... }:

{ lib
, pkgs
, ... }:
let
  secretName = "mailbackup-client";
in
{
  sops.secrets.mailbackup-client = {
    sopsFile = lib.mine.secretFile "mail-backup/${secretName}";
    format = "binary";
    path = "/etc/${secretName}";
    mode = "0600";
  };

  services.rsnapshot = {
    enable = true;

    extraConfig = ''
      snapshot_root	/var/rsnapshot/
      ssh_args	-i /etc/${secretName}
      rsync_short_args	-az
      rsync_long_args	--delete --numeric-ids --delete-excluded

      retain	daily	7
      retain	weekly	8

      backup	backup@${mailDomain}:/daily.0/	mail/
    '';
  };

  systemd.services = {
    # runs after the mail host's own daily snapshot at 03:30, so daily.0 is fresh
    rsnapshot-daily = {
      startAt = "05:00";
      serviceConfig.Type = "oneshot";
      script = "${pkgs.rsnapshot}/bin/rsnapshot -c /etc/rsnapshot.conf daily";
    };
    # catch-up can fire both timers at once, and rsnapshot's lockfile fails the second
    rsnapshot-weekly = {
      startAt = "Sun 05:30";
      after = [ "rsnapshot-daily.service" ];
      serviceConfig.Type = "oneshot";
      script = "${pkgs.rsnapshot}/bin/rsnapshot -c /etc/rsnapshot.conf weekly";
    };
  };
  systemd.timers.rsnapshot-daily.timerConfig.Persistent = true;
  systemd.timers.rsnapshot-weekly.timerConfig.Persistent = true;
}
