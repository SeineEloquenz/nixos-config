{ pkgs
, ... }:

{
  services.rsnapshot = {
    enable = true;

    extraConfig = ''
      retain	daily	2
      retain	hourly	1
      retain	weekly	12

      snapshot_root	/var/rsnapshot

      cmd_postexec	${pkgs.coreutils}/bin/chown -R backup:virtualMail /var/rsnapshot

      backup	/var/vmail/	localhost/
    '';

    cronIntervals = {
      hourly = "0 * * * *";
      daily  = "30 3 * * *";
      weekly = "0 4 * * 0";
      yearly = "30 4 1 1 *";
    };
  };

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
