{ rproxy }:

{ config
, pkgs
, lib
, options
, ... }:

let

  package = pkgs.nextcloud28;

  secretDir = "/etc";

  mkCloudSecret = { name, keyFile }: {
    name = name;
    destDir = secretDir;
    user = "nextcloud";
    group = "nextcloud";
    keyFile = lib.fleet.mkKeyFile "${keyFile}";
  };

  localhost = config.networking.hostName;
  domain = "mondcarion.group";

  host = "cloud.${domain}";

  datapath = "/data";

  adminuser = "admin";

in {
  deployment.keys = {
    admin-pass = mkCloudSecret {
      name = "nextcloud-admin-pass";
      keyFile = "nextcloud/admin-pass";
    };
    secrets-json = mkCloudSecret {
      name = "nextcloud-secrets.json";
      keyFile = "nextcloud/secrets.json";
    };
  };

  networking.firewall.allowedTCPPorts = [
    80
  ];

  services.nextcloud = {
    enable = true;
    inherit package;

    caching.redis = true;
    configureRedis = true;

    hostName = host;

    webfinger = true;

    datadir = "${datapath}/nextcloud";

    maxUploadSize = "25G";

    config = {
      adminpassFile = "${secretDir}/nextcloud-admin-pass";
      dbtype = "mysql";
      dbuser = "nextcloud";
      dbname = "nextcloud";
      dbtableprefix = "oc_";

      overwriteProtocol = "https";
      
      extraTrustedDomains = [
        localhost
      ];

      trustedProxies = [
        rproxy
      ];
    };

    database.createLocally = true;

    autoUpdateApps.enable = true;

    extraOptions = {
      
      mail_smtpmode = "smtp";
      mail_smtpsecure = "tls";
      mail_sendmailmode = "smtp";
      mail_from_address = "no-reply";
      mail_domain = domain;
      mail_smtpauthtype = "PLAIN";
      mail_smtpauth = 1;
      mail_smtphost = "mail.${domain}";
      mail_smtpport = "587";
      mail_smtpname = "no-reply@${domain}";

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

      memories.exiftool = lib.getExe pkgs.exiftool;
      memories.vod.ffmpeg = "${pkgs.ffmpeg-headless}/bin/ffmpeg";
      memories.vod.ffprobe = "${pkgs.ffmpeg-headless}/bin/ffprobe";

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

  # Meeded for Memories App
  systemd.services.nextcloud-cron = {
    path = [ pkgs.perl ];
  };

  systemd.timers.nextcloud-cron = {
    wantedBy = [ "timers.target" ];
    after = [ "nextcloud-setup.service" ];
    timerConfig.OnBootSec = "5m";
    timerConfig.OnUnitActiveSec = "5m";
    timerConfig.Unit = "nextcloud-preview-cron.service";
  };

  nextcloud-preview-cron = {
    after = [ "nextcloud-setup.service" ];
    environment.NEXTCLOUD_CONFIG_DIR = "${datadir}/config";
    serviceConfig.Type = "oneshot";
    serviceConfig.ExecStart = "${config.services.nextcloud.occ}/bin/nextcloud-occ preview:pre-generate";
    startAt = "";
  };

  services.mysqlBackup = {
    enable = true;
    location = "${datapath}/mysqlbackup";
    databases = [
      "nextcloud"
    ];
  };
}
