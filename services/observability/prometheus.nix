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

    # agents replay their disk queues in parallel after an outage, so samples arrive out of order
    configText = ''
      storage:
        tsdb:
          out_of_order_time_window: 1h
    '';

    extraFlags = [
      "--web.enable-remote-write-receiver"
      "--storage.tsdb.retention.size=${retentionSize}"
    ];
  };
}
