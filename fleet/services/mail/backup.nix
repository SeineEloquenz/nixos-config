{ pkgs
, lib
, ... }:

let
  secretName = "mailbackup-server";
in
{
  mailserver.backup = {
    enable = true;
    retain = {
      daily = 2;
      hourly = 1;
      weekly = 12;
    };
    cmdPostexec = "${pkgs.coreutils}/bin/chown -R backup:virtualMail /var/rsnapshot";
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
    openssh.authorizedKeys.keys = [ "command=\"${pkgs.rrsync}/bin/rrsync -ro /var/rsnapshot/\"  ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIV8sfqNFIuqJUocjvgAX7okClBJp3CXxArAx88RPRNj backup@mail" ];
  };
}
