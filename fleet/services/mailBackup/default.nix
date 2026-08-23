{ mailDomain
, ... }:

{ pkgs
, lib
, ... }:
let
  secretName = "mailbackup-client";
in
{
  sops.secrets.mailbackup-client = {
    sopsFile = lib.fleet.secretFile "mail-backup/${secretName}";
    format = "binary";
    path = "/etc/${secretName}";
    mode = "0600";
  };

  systemd.services.mailbackup = {
    description = "Mail backup";

    path = with pkgs; [ rsync openssh ]; 

    script = ''
      mkdir -p /var/mailbackup
      rsync -avz -e "ssh -i /etc/mailbackup-client" --delete backup@${mailDomain}: /var/mailbackup
    '';

    wantedBy = [ "multi-user.target" ];
  };

  systemd.timers.mailbackup = {
    description = "Mail backup timer";
    timerConfig = {
      OnCalendar = "*-*-* 03:00:00";
      Persistent = true;
    };
    wantedBy = [ "timers.target" ];
  };
}
