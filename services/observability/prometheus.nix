{ ... }:

let
  bind = "127.0.0.1";
  port = 9090;

  retentionTime = "90d";
  retentionSize = "10GB";
in
{
  services.prometheus = {
    enable = true;

    listenAddress = bind;

    inherit port retentionTime;

    scrapeConfigs = [ ];

    extraFlags = [
      "--web.enable-remote-write-receiver"
      "--storage.tsdb.retention.size=${retentionSize}"
    ];
  };
}
