{ domain
, extraDomains ? []
, mailDomain }:

{ config
, pkgs
, lib
, ... }:

let

  package = pkgs.nextcloud35;

  # PHP 8.4.27 fixes CVE-2026-109618 and CVE-2026-109619. Remove once nixos-unstable ships it.
  php = (import (builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/c53532a938651ed45ebef072c8da6e74256e7072.tar.gz";
    sha256 = "06k3zmmcj5d88ia0qaymmrna53snli8l7c1626yv0aydxqshllsi";
  }) { inherit (pkgs.stdenv.hostPlatform) system; }).php84;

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

  dataDir = "${datapath}/nextcloud";

in {
  sops.secrets.secrets-json = mkCloudSecret {
    name = "nextcloud-secrets.json";
    keyPath = "cloud/nextcloud-secrets.json";
  };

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
    url = "https://${host}";
    tokenFile = "${secretDir}/nextcloud-metrics-token";
  };

  services.fleetTelemetry.scrape.nextcloud = "127.0.0.1:9205";

  services.nextcloud = {
    enable = true;
    inherit package;
    phpPackage = php;

    appstoreEnable = true;

    caching.redis = true;
    configureRedis = true;

    hostName = host;
    https = true;

    webfinger = true;

    datadir = dataDir;

    maxUploadSize = "25G";

    config = {
      dbtype = "mysql";
      dbuser = "nextcloud";
      dbname = "nextcloud";
    };

    database.createLocally = true;

    autoUpdateApps.enable = true;

    extraApps = { inherit (package.packages.apps) user_oidc; };

    settings = {
      default_phone_region = "DE";

      log_type = "systemd";

      trusted_domains = [
        localhost
      ] ++ extraDomains;

      "integrity.check.disabled" = true;

      allow_multiple_user_backends = if lib.mine.sso.only then 0 else 1;
      token_auth_enforced = lib.mine.sso.only;
      user_oidc.use_pkce = true;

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

  services.redis.package = pkgs.valkey;

  services.nginx.virtualHosts."${host}".extraConfig = ''
    proxy_buffering off;
  '';

  systemd.services."nextcloud-setup" = {
    requires = [ "mysql.service" ];
    after = [ "mysql.service" ];
  };

  sops.secrets.oidc-nextcloud = lib.mine.sso.secret "nextcloud";

  systemd.services.nextcloud-oidc-provider = {
    after = [ "nextcloud-setup.service" ];
    requires = [ "nextcloud-setup.service" ];
    wantedBy = [ "multi-user.target" ];
    restartTriggers = [ config.sops.secrets.oidc-nextcloud.sopsFile ];
    environment.NEXTCLOUD_CONFIG_DIR = "${dataDir}/config";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${config.services.nextcloud.occ}/bin/nextcloud-occ user_oidc:provider OpenID \
        --clientid=nextcloud \
        --clientsecret="$(< ${config.sops.secrets.oidc-nextcloud.path})" \
        --discoveryuri=${lib.mine.sso.issuer "nextcloud"}/.well-known/openid-configuration \
        --scope="openid email profile" \
        --unique-uid=0 \
        --mapping-uid=preferred_username \
        --mapping-display-name=name \
        --mapping-email=email
    '';
  };

  systemd.services.nextcloud-preview-cron = {
    after = [ "nextcloud-setup.service" ];
    environment.NEXTCLOUD_CONFIG_DIR = "${dataDir}/config";
    serviceConfig.Type = "oneshot";
    serviceConfig.ExecStart = "${config.services.nextcloud.occ}/bin/nextcloud-occ preview:pre-generate";
    startAt = "hourly";
  };

  services.mysql.settings.mysqld.innodb_log_file_size = "256M";

  services.mysqlBackup = {
    enable = true;
    location = "${datapath}/mysqlbackup";
    databases = [
      "nextcloud"
    ];
  };
}
