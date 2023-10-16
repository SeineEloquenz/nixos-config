{ config, pkgs, ...}:{
  programs.idrac-6 = {
    enable = true;
    hosts = [
      {
        host = "192.168.178.61";
        port = "5900";
        user = "root";
        secret = "rack-0";
      }
    ];
  };
}
