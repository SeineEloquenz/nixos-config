{ pkgsUnstable, ... }:
let
  rustdesk-server = pkgsUnstable.rustdesk-server;
in
{
  networking.firewall.allowedTCPPorts = [
    21115 21116 21117 21118 21119
    8000
  ];
  networking.firewall.allowedUDPPorts = [ 21116 ];

  users.users.rustdesk = {
    isSystemUser = true;
    group = "rustdesk";
  };
  users.groups.rustdesk = {};

  systemd.services.rustdesk-signal = {
    unitConfig = {
      Description = "Rustdesk Signal Server";
    };
    serviceConfig = {
      Type = "simple";
      LimitNOFile = "1000000";
      ExecStart = "${rustdesk-server}/bin/hbbs -k _";
      WorkingDirectory = "/var/lib/rustdesk";
      StateDirectory = "rustdesk";
      User = "rustdesk";
      Group = "rustdesk";
      Restart = "always";
      RestartSec = "10";
    };
    wantedBy = [ "multi-user.target" ];
  };

  systemd.services.rustdesk-relay = {
    unitConfig = {
      Description = "Rustdesk Relay Server";
    };
    serviceConfig = {
      Type = "simple";
      LimitNOFile = "1000000";
      ExecStart = "${rustdesk-server}/bin/hbbr -k _";
      WorkingDirectory = "/var/lib/rustdesk";
      StateDirectory = "rustdesk";
      User = "rustdesk";
      Group = "rustdesk";
      Restart = "always";
      RestartSec = "10";
    };
    wantedBy = [ "multi-user.target" ];
  };
}
