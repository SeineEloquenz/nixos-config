{ pkgs, hostsInfo, ... }:

let

  src = pkgs.fetchFromGitHub {
    owner = "nmaggioni";
    repo = "r710-fan-controller";
    rev = "d2d2a03e160ff6051de98a69864da55be9ed2645";
    hash = "sha256-zL4axUn74hUav2zYL6USklq4lKIaSQlLJtWGr/GTYeo=";
  };

  python = pkgs.python3.withPackages (p: [ p.pyyaml p.pysensors ]);

  config = pkgs.writeText "fan_control.yaml" (builtins.toJSON {
    general = {
      debug = false;
      interval = 15;
    };
    hosts = [{
      name = hostsInfo.hypervisor.name;
      hysteresis = 3;
      temperatures = [ 30 37 55 ];
      speeds = [ 5 10 15 ];
    }];
  });

in {

  systemd.services.fan-control = {
    description = "Temperature-based fan speed controller";
    wantedBy = [ "multi-user.target" ];
    path = [ pkgs.ipmitool ];
    serviceConfig = {
      ExecStart = "${python}/bin/python3 -u ${src}/fan_control.py -c ${config}";
      Restart = "always";
      RestartSec = 15;
    };
  };
}
