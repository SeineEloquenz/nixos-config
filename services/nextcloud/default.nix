{ rproxy
, domain
, extraDomains ? []
, mailDomain }:

{ config
, pkgs
, lib
, options
, ... }:

let

  package = pkgs.nextcloud34;

  secretDir = "/etc";

  mkCloudSecret = { name, keyPath }: {
    sopsFile = lib.mine.secretFile keyPath;
    format = "binary";
    path = "${secretDir}/${name}";
    owner = "nextcloud";
    group = "nextcloud";
  };

  localhost = config.networking.hostName;

  host = "cloud.${domain}";

  datapath = "/data";

  adminuser = "admin";

  dataDir = "${datapath}/nextcloud";

in {
  sops.secrets = {
    admin-pass = mkCloudSecret {
      name = "nextcloud-admin-pass";
      keyPath = "cloud/nextcloud-admin-pass";
    };
    secrets-json = mkCloudSecret {
      name = "nextcloud-secrets.json";
      keyPath = "cloud/nextcloud-secrets.json";
    };
  };

  networking.firewall.allowedTCPPorts = [
    80
  ];

  sops.secrets.nextcloud-metrics-token = {
    sopsFile = lib.mine.secretFile "cloud/nextcloud-metrics-token";
    format = "binary";
    path = "${secretDir}/nextcloud-metrics-token";
    owner = "nextcloud-exporter";
  };

  services.prometheus.exporters.nextcloud = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 9205;
    url = "http://127.0.0.1";
    tokenFile = "${secretDir}/nextcloud-metrics-token";
  };

  services.fleetTelemetry.scrape.nextcloud = "127.0.0.1:9205";

  services.nextcloud = {
    enable = true;
    inherit package;

    appstoreEnable = true;

    caching.redis = true;
    configureRedis = true;

    hostName = host;

    webfinger = true;

    datadir = dataDir;

    maxUploadSize = "25G";

    settings = {
      default_phone_region = "DE";

      overwrite_protocol = "https";

      log_type = "systemd";

      trusted_domains = [
        localhost
      ] ++ extraDomains;

      trusted_proxies = [
        rproxy
      ];
    };

    config = {
      adminpassFile = "${secretDir}/nextcloud-admin-pass";
      dbtype = "mysql";
      dbuser = "nextcloud";
      dbname = "nextcloud";
    };

    database.createLocally = true;

    autoUpdateApps.enable = true;

    settings = {
      "integrity.check.disabled" = true;

      maintenance_window_start = 3;
      
      mail_smtpmode = "smtp";
      mail_smtpsecure = "ssl";
      mail_sendmailmode = "smtp";
      mail_from_address = "no-reply";
      mail_domain = mailDomain;
      mail_smtpauthtype = "PLAIN";
      mail_smtpauth = true;
      mail_smtphost = "mail.${mailDomain}";
      mail_smtpport = 465;
      mail_smtpname = "no-reply@${mailDomain}";

      preview_max_memory = 8192;
      preview_max_filesize_image = 256;
      enabledPreviewProviders = [
        "OC\\Preview\\Image"
        "OC\\Preview\\HEIC"
        "OC\\Preview\\TIFF"
        "OC\\Preview\\Movie"
        "OC\\Preview\\MKV"
        "OC\\Preview\\MP4"
        "OC\\Preview\\AVI"
      ];
      preview_ffmpeg_path = "${pkgs.ffmpeg-headless}/bin/ffmpeg";
    };

    phpOptions = {
      "opcache.jit" = "tracing";
      "opcache.jit_buffer_size" = "128M";
      "opcache.interned_strings_buffer" = "32";
      "opcache.memory_consumption" = "256";
      "opcache.revalidate_freq" = "60";
    };

    secretFile = "${secretDir}/nextcloud-secrets.json";
  };

  services.nginx.virtualHosts."${host}".extraConfig = ''
    proxy_buffering off;
  '';

  systemd.services."nextcloud-setup" = {
    requires = [ "mysql.service" ];
    after = [ "mysql.service" ];
  };

  systemd.services.nextcloud-preview-cron = {
    after = [ "nextcloud-setup.service" ];
    environment.NEXTCLOUD_CONFIG_DIR = "${dataDir}/config";
    serviceConfig.Type = "oneshot";
    serviceConfig.ExecStart = "${config.services.nextcloud.occ}/bin/nextcloud-occ preview:pre-generate";
    startAt = "60m";
  };

  services.mysqlBackup = {
    enable = true;
    location = "${datapath}/mysqlbackup";
    databases = [
      "nextcloud"
    ];
  };
}
