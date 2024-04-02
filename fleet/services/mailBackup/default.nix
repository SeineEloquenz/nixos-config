{ mailDomain
, ... }:

{ pkgs
, lib
, ... }:
let
  secretName = "mailbackup-client";
in
{
  deployment.keys.mailbackup-client = {
    name = secretName;
    destDir = "/etc";
    keyFile = lib.fleet.mkKeyFile secretName;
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
