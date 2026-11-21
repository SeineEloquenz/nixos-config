{ domain
, extraDomains ? []
, mailDomain }:

{ config
, pkgs
, lib
, ... }:

let

  package = pkgs.nextcloud35;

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

    appstoreEnable = false;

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

    extraApps = {
      inherit (package.packages.apps)
        checksum
        contacts
        dav_push
        files_automatedtagging
        gpoddersync
        groupfolders
        impersonate
        previewgenerator
        quota_warning
        user_oidc;

      # nixpkgs lags behind the installed version, and Nextcloud does not support app downgrades
      calendar = pkgs.fetchNextcloudApp {
        url = "https://github.com/nextcloud-releases/calendar/releases/download/v6.7.0/calendar-v6.7.0.tar.gz";
        hash = "sha256-PY4kcWMg7OeiTClmeB85xLI2F+5EI4aK0vETqsrICs4=";
        license = "agpl3Plus";
      };
      forms = pkgs.fetchNextcloudApp {
        url = "https://github.com/nextcloud-releases/forms/releases/download/v5.4.3/forms-v5.4.3.tar.gz";
        hash = "sha256-fB48oZDFJpSOVKI1+++NNQgh0kt80QMfzplQhjxBq0g=";
        license = "agpl3Plus";
      };
    };

    # push notifications for sync clients; the module adds the app and the /push/ location.
    # The push server reaches Nextcloud through the loopback listener from site.nix.
    notify_push.enable = true;

    settings = {
      default_phone_region = "DE";

      log_type = "systemd";

      trusted_domains = [
        localhost
      ] ++ extraDomains;

      "integrity.check.disabled" = true;

      # notify_push connects from loopback and must be trusted to pass on client addresses
      trusted_proxies = [ "127.0.0.1" ];

      # notify_push's config.php parser rejects mysql without dbpassword, even with socket auth;
      # the module's DATABASE_URL (socket) takes precedence once parsing succeeds
      dbpassword = "";

      # federated shares stream files through this server; the default 30s cuts off
      # downloads of large files mid-transfer with a 500
      "davstorage.request_timeout" = 600;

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
      ${config.services.nextcloud.occ}/bin/nextcloud-occ config:app:set user_oidc allow_multiple_user_backends \
        --type=string --lazy --value=${if lib.mine.sso.only then "0" else "1"}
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
