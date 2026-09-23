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

    cronIntervals = {
      daily  = "30 3 * * *";
      weekly = "0 4 * * 0";
    };
  };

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
      "command=\"${pkgs.rrsync}/bin/rrsync -ro /var/rsnapshot/\"  ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIV8sfqNFIuqJUocjvgAX7okClBJp3CXxArAx88RPRNj backup@mail"
    ];
  };
}
