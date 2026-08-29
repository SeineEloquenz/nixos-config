{ config, lib, pkgs, ... }:

let
  cfg = config.services.fleetTelemetry;

  bind = "127.0.0.1";

  ports = {
    postgres = 9187;
    mysql = 9104;
    nginx = 9113;
    systemd = 9100;
  };

  scrape = name: port: { "${name}" = "${bind}:${toString port}"; };

  # mysqld_exporter requires an explicit user even for socket auth
  mysqlClientConf = pkgs.writeText "mysqld-exporter.cnf" ''
    [client]
    socket = /run/mysqld/mysqld.sock
    user = ${config.services.mysql.user}
  '';
in
{
  config = lib.mkMerge [

    {
      # unconditional: the gateway host runs no agent, yet its own units still need alerting
      services.prometheus.exporters.node = {
        enable = true;
        listenAddress = bind;
        port = ports.systemd;
        enabledCollectors = [ "systemd" "pressure" ];
        extraFlags = [
          "--collector.disable-defaults"
          ''--collector.systemd.unit-include=.+\.service''
          ''--collector.systemd.unit-exclude=(nix-daemon|sshd|modprobe|.*getty|systemd-fsck|systemd-coredump|user|user-runtime-dir|session)@.*''
        ];
      };

      services.fleetTelemetry.scrape = scrape "systemd" ports.systemd;
    }

    (lib.mkIf cfg.enable (lib.mkMerge [

      (lib.mkIf config.services.postgresql.enable {
        services.prometheus.exporters.postgres = {
          enable = true;
          listenAddress = bind;
          port = ports.postgres;
          runAsLocalSuperUser = true;
        };

        services.fleetTelemetry.scrape = scrape "postgres" ports.postgres;
      })

      (lib.mkIf config.services.mysql.enable {
        services.prometheus.exporters.mysqld = {
          enable = true;
          listenAddress = bind;
          port = ports.mysql;
          runAsLocalSuperUser = true;
          configFile = mysqlClientConf;
        };

        services.fleetTelemetry.scrape = scrape "mysql" ports.mysql;
      })

      (lib.mkIf config.services.nginx.enable {
        services.nginx.statusPage = true;

        services.prometheus.exporters.nginx = {
          enable = true;
          listenAddress = bind;
          port = ports.nginx;
          scrapeUri = "http://${bind}/nginx_status";
        };

        services.fleetTelemetry.scrape = scrape "nginx" ports.nginx;
      })

    ]))
  ];
}
