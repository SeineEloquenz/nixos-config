{ config, lib, pkgs, ... }:

let
  wallet = "41vDmMmbm4WQjXAtFnpKsvJQHpzw45Jj5i5ig54DGX85AZgPyFyAh7x2qFC9WKh6p51khBF1tZabTKgszFsCGT84R7Tiqfd";
in
{
  services.xmrig = {
    enable = true;
    package = pkgs.xmrig-mo;
    settings = {
      autosave = false;
      donate-level = 0;
      cpu = {
        enabled = true;
        huge-pages = true;
        priority = 0;
      };
      opencl = lib.mkDefault false;
      cuda = false;
      pools = [{
        url = "gulf.moneroocean.stream:20128";
        user = wallet;
        pass = config.networking.hostName;
        keepalive = true;
        tls = true;
      }];
    };
  };

  systemd.services.xmrig.serviceConfig = {
    Nice = 19;
    CPUSchedulingPolicy = "idle";
    IOSchedulingClass = "idle";
  };
}
