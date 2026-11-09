{ lib, ... }:

{
  sops.secrets.quits-env = {
    sopsFile = lib.mine.secretFile "heap/quits-env";
    format = "binary";
    path = "/etc/quits-server.env";
  };

  services.quits-server = {
    enable = true;
    port = 8080;
    behindProxy = true;
    environmentFile = "/etc/quits-server.env";
    metrics.enable = true;

    androidCertSha256 = [
      "23:F2:05:A9:19:B0:8F:F7:29:BA:E4:21:51:22:47:D9:FF:0E:FC:16:8B:21:A0:1F:A4:C7:47:C1:8A:A9:8B:47"
      "C0:BF:E8:EA:94:B1:CC:35:63:C4:1A:7F:C5:79:C9:87:AD:4D:A5:16:C0:D0:BD:94:35:D8:8C:EF:E4:CB:68:B5"
    ];

    extraEnvironment = {
      QUITS_MAX_GROUPS = "10000";
    };
  };

  services.fleetTelemetry.scrape.quits = "127.0.0.1:9109";
}
