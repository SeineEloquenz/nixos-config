{ config, lib, pkgs, ... }:

let
  bind = "127.0.0.1";

  # one instance per connection, device or login, so failures are transient and the
  # instance names unbounded. Long-running templates (kresd@, systemd-nspawn@) are
  # absent on purpose so their failures still alert.
  transientUnits = [
    "container-getty"
    "getty"
    "modprobe"
    "nix-daemon"
    "serial-getty"
    "session"
    "sshd"
    "sshd-vsock"
    "systemd-coredump"
    "systemd-fsck"
    "user"
    "user-runtime-dir"
  ];

  ports = {
    postgres = 9187;
    mysql = 9104;
    nginx = 9113;
    nginxStatus = 8999;
    systemd = 9100;
  };


  host = config.networking.hostName;

  # ACME renewal failures already surface as failed units; this catches the other case,
  # a cert quietly ageing out. Also covers the mTLS PKI, which nothing else watches.
  certGlobs =
    [ "/var/lib/acme/*/cert.pem" ]
    ++ lib.optional (builtins.pathExists (../../files/otel + "/${host}.pem")) "${../../files/otel + "/${host}.pem"}"
    ++ lib.optional (host == "obs") "${../../files/otel/obs-server.pem}";

  textfileDir = "/var/lib/node-exporter-textfile";

  certExporter = pkgs.writeShellScript "cert-expiry-metrics" ''
    set -u
    PATH=${lib.makeBinPath [ pkgs.openssl pkgs.coreutils pkgs.gnused pkgs.gnugrep ]}
    # same filesystem as the destination, so the rename below is atomic
    tmp=$(mktemp -p ${textfileDir})
    for f in ${lib.concatStringsSep " " certGlobs}; do
      [ -r "$f" ] || continue
      end=$(openssl x509 -enddate -noout -in "$f" 2>/dev/null | cut -d= -f2) || continue
      [ -n "$end" ] || continue
      ts=$(date -d "$end" +%s 2>/dev/null) || continue
      cn=$(openssl x509 -subject -noout -in "$f" 2>/dev/null | grep -oE 'CN *= *[^,]+' | sed 's/CN *= *//' | head -1)
      printf 'ssl_cert_not_after_seconds{path="%s",cn="%s"} %s\n' "$f" "''${cn:-unknown}" "$ts"
    done > "$tmp"
    chmod 0644 "$tmp"
    mv "$tmp" ${textfileDir}/ssl_cert.prom
  '';

  scrape = name: port: { "${name}" = "${bind}:${toString port}"; };

  # mysqld_exporter requires an explicit user even for socket auth
  mysqlClientConf = pkgs.writeText "mysqld-exporter.cnf" ''
    [client]
    socket = /run/mysqld/mysqld.sock
    user = ${config.services.mysql.user}
  '';
in
{
  config = lib.mkIf config.services.opentelemetry-collector.enable (lib.mkMerge [

    {
      services.prometheus.exporters.node = {
        enable = true;
        listenAddress = bind;
        port = ports.systemd;
        enabledCollectors = [ "systemd" "pressure" "textfile" ];
        extraFlags = [
          "--collector.disable-defaults"
          "--collector.textfile.directory=${textfileDir}"
          ''--collector.systemd.unit-include=.+\.service''
          # the sole unit filter, queries downstream rely on these never being exported
          ''--collector.systemd.unit-exclude=(${lib.concatStringsSep "|" transientUnits})@.*''
        ];
      };

      services.fleetTelemetry.scrape = scrape "systemd" ports.systemd;

      # acme renews on its own schedule, so poll rather than hook into it
      systemd.tmpfiles.rules = [ "d ${textfileDir} 0755 root root -" ];

      systemd.services.cert-expiry-metrics = {
        description = "Write TLS certificate expiry metrics for node_exporter";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = certExporter;
        };
        startAt = "hourly";
      };

      systemd.timers.cert-expiry-metrics.timerConfig.Persistent = true;
    }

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
      # services.nginx.statusPage would claim 127.0.0.1 and localhost on port 80
      services.nginx.virtualHosts."nginx-status" = {
        listen = [ { addr = bind; port = ports.nginxStatus; } ];
        locations."/nginx_status".extraConfig = ''
          stub_status on;
          access_log off;
        '';
      };

      services.prometheus.exporters.nginx = {
        enable = true;
        listenAddress = bind;
        port = ports.nginx;
        scrapeUri = "http://${bind}:${toString ports.nginxStatus}/nginx_status";
      };

      services.fleetTelemetry.scrape = scrape "nginx" ports.nginx;

      # journald over /dev/log
      services.nginx.commonHttpConfig = ''
        log_format json_access escape=json
          '{"remote_addr":"$remote_addr","method":"$request_method","uri":"$uri",'
          '"status":$status,"bytes":$body_bytes_sent,"host":"$host",'
          '"request_time":$request_time,"upstream_time":"$upstream_response_time",'
          '"referer":"$http_referer","user_agent":"$http_user_agent"}';
        access_log syslog:server=unix:/dev/log,nohostname,tag=nginx_access,severity=info json_access;
      '';
    })

  ]);
}
