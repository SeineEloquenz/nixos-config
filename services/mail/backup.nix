{ pkgs
, ... }:

{
  services.rsnapshot = {
    enable = true;

    extraConfig = ''
      retain	daily	2
      retain	weekly	12

      snapshot_root	/var/rsnapshot

      rsync_long_args	--delete --numeric-ids --relative --delete-excluded --chmod=Dg+rx,Fg+r

      backup	/var/vmail/	localhost/
    '';
  };

  systemd.services = {
    rsnapshot-daily = {
      startAt = "03:30";
      serviceConfig.Type = "oneshot";
      script = "${pkgs.rsnapshot}/bin/rsnapshot -c /etc/rsnapshot.conf daily";
    };
    # catch-up can fire both timers at once, and rsnapshot's lockfile fails the second
    rsnapshot-weekly = {
      startAt = "Sun 04:00";
      after = [ "rsnapshot-daily.service" ];
      serviceConfig.Type = "oneshot";
      script = "${pkgs.rsnapshot}/bin/rsnapshot -c /etc/rsnapshot.conf weekly";
    };
  };
  systemd.timers.rsnapshot-daily.timerConfig.Persistent = true;
  systemd.timers.rsnapshot-weekly.timerConfig.Persistent = true;

  systemd.tmpfiles.rules = [ "d /var/rsnapshot 0750 root virtualMail -" ];

  services.rsyncd = {
    enable = true;
    socketActivated = true;
    settings.sections = {
      mail = {
        path = "/var/rsnapshot";
        "max connections" = 1;
        list = false;
      };
    };
  };

  users.users.backup = {
    group = "virtualMail";
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "restrict,command=\"${pkgs.rrsync}/bin/rrsync -ro /var/rsnapshot/\"  ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIV8sfqNFIuqJUocjvgAX7okClBJp3CXxArAx88RPRNj backup@mail"
    ];
  };
}
