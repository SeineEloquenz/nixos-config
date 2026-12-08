{ domain }:
{ config, lib, pkgs, ... }:
let
  host = "auth.${domain}";
  port = 8443;
  certDir = config.security.acme.certs.${host}.directory;

  admins = "lab_admins";
  usersOf = client: "${client}_users";

  people = {
    seineeloquenz = {
      displayName = "Alexander Linder";
      mail = [ "seine@eloque.nz" "me@a-linder.de" ];
      admin = true;
    };
    hansjoerglinder = {
      displayName = "Hansjörg Linder";
      mail = [ "info@linder-metallbau.de" ];
      access = [ "nextcloud" ];
    };
    marionlinder = {
      displayName = "Marion Linder";
      mail = [ "marion.linder@gmx.de" ];
      access = [ "nextcloud" ];
    };
    lindidererste = {
      displayName = "Sebastian Linder";
      mail = [ "s_linder@gmx.de" ];
      access = [ "nextcloud" ];
    };
    kaffee_auf_ex = {
      displayName = "Yasmin Schweiger";
      mail = [ "yasmin.l.schweiger@gmail.com" ];
      access = [ "nextcloud" "immich" "tandoor" "justshop" "grist" ];
    };
    miatu = {
      displayName = "Mia Bräuer";
      mail = [ "miatu122618@gmail.com" ];
      access = [ "nextcloud" ];
    };
    greedismyway = {
      displayName = "Niclas Bräuer";
      mail = [ "niclasbraeuer@posteo.com" ];
      access = [ "nextcloud" ];
    };
  };

  clients = {
    actual = {
      displayName = "Actual";
      originUrl = "https://actual.${domain}/openid/callback";
      originLanding = "https://actual.${domain}";
      enableLegacyCrypto = true;
    };
    audiobookshelf = {
      displayName = "Audiobookshelf";
      originUrl = [
        "https://audio.${domain}/auth/openid/callback"
        "https://audio.${domain}/auth/openid/mobile-redirect"
      ];
      originLanding = "https://audio.${domain}";
    };
    calibre = {
      displayName = "Calibre";
      originUrl = "https://books.${domain}/login/oidc/authorized";
      originLanding = "https://books.${domain}/link/oidc";
    };
    forgejo = {
      displayName = "Forgejo";
      originUrl = "https://code.${domain}/user/oauth2/kanidm/callback";
      originLanding = "https://code.${domain}/user/login";
    };
    ghostfolio = {
      displayName = "Ghostfolio";
      originUrl = "https://depot.${domain}/api/auth/oidc/callback";
      originLanding = "https://depot.${domain}";
      allowInsecureClientDisablePkce = true;
    };
    grafana = {
      displayName = "Grafana";
      originUrl = "https://obs.${domain}/login/generic_oauth";
      originLanding = "https://obs.${domain}";
      claimMaps.grafana_role = {
        joinType = "array";
        valuesByGroup.${admins} = [ "GrafanaAdmin" ];
      };
    };
    immich = {
      displayName = "Immich";
      originUrl = [
        "https://photos.${domain}/auth/login"
        "https://photos.${domain}/user-settings"
        "https://photos.${domain}/api/oauth/mobile-redirect"
      ];
      originLanding = "https://photos.${domain}";
    };
    justshop = {
      displayName = "justshop";
      originUrl = [
        "nz.eloque.justshop://oauth"
        "nz.eloque.justshop.dev://oauth"
      ];
      originLanding = "https://justshop.${domain}";
    };
    miniflux = {
      displayName = "Miniflux";
      originUrl = "https://rss.${domain}/oauth2/oidc/callback";
      originLanding = "https://rss.${domain}/oauth2/oidc/redirect";
    };
    nextcloud = {
      displayName = "Nextcloud";
      originUrl = "https://cloud.${domain}/apps/user_oidc/code";
      originLanding = "https://cloud.${domain}";
    };
    orcacloud = {
      displayName = "OrcaSlicer Cloud";
      originUrl = "https://orca.${domain}/orcaslicer-login/oidc/callback";
      originLanding = "https://orca.${domain}";
    };
    paperless = {
      displayName = "Paperless";
      originUrl = "https://docs.${domain}/accounts/oidc/kanidm/login/callback/";
      originLanding = "https://docs.${domain}";
    };
    matrix = {
      displayName = "Matrix";
      originUrl = "https://matrix.${domain}/_matrix/client/unstable/login/sso/callback/matrix";
      originLanding = "https://matrix.${domain}";
    };
    grist = {
      displayName = "Grist";
      originUrl = "https://forms.${domain}/oauth2/callback";
      originLanding = "https://forms.${domain}";
    };
    rpodder = {
      displayName = "rpodder";
      originUrl = "https://podcasts.${domain}/auth/sso/callback";
      originLanding = "https://podcasts.${domain}";
      allowInsecureClientDisablePkce = true;
    };
    tandoor = {
      displayName = "Tandoor";
      originUrl = "https://recipes.${domain}/accounts/oidc/kanidm/login/callback/";
      originLanding = "https://recipes.${domain}";
    };
  };

  mkSecret = file: {
    sopsFile = lib.mine.secretFile file;
    format = "binary";
    owner = "kanidm";
  };
in
{
  sops.secrets = {
    kanidm-admin-password = mkSecret "auth/admin-password";
    kanidm-idm-admin-password = mkSecret "auth/idm-admin-password";
  } // lib.mapAttrs' (name: _:
    lib.nameValuePair "oidc-${name}" (lib.mine.sso.secret name // { owner = "kanidm"; })) clients;

  services.kanidm = {
    package = pkgs.kanidmWithSecretProvisioning_1_12;

    server.enable = true;
    server.settings = {
      origin = "https://${host}";
      domain = host;
      bindaddress = "127.0.0.1:${toString port}";
      tls_chain = "${certDir}/fullchain.pem";
      tls_key = "${certDir}/key.pem";
    };

    provision = {
      enable = true;
      adminPasswordFile = config.sops.secrets.kanidm-admin-password.path;
      idmAdminPasswordFile = config.sops.secrets.kanidm-idm-admin-password.path;

      groups = lib.genAttrs ([ admins ] ++ map usersOf (lib.attrNames clients)) (_: { });

      persons = lib.mapAttrs (_: person: {
        inherit (person) displayName;
        mailAddresses = person.mail;
        groups = lib.optional (person.admin or false) admins
          ++ map usersOf (person.access or [ ]);
      }) people;

      systems.oauth2 = lib.mapAttrs (name: client: client // {
        basicSecretFile = config.sops.secrets."oidc-${name}".path;
        preferShortUsername = true;
        scopeMaps = lib.genAttrs [ admins (usersOf name) ] (_: [ "openid" "email" "profile" ]);
      }) clients;
    };
  };

  assertions = lib.mapAttrsToList (name: person: {
    assertion = lib.all (client: clients ? ${client}) (person.access or [ ]);
    message = "kanidm person ${name} has access to an unknown client";
  }) people;

  systemd.services.kanidm = {
    wants = [ "acme-${host}.service" ];
    after = [ "acme-${host}.service" ];
    serviceConfig.SupplementaryGroups = [ config.security.acme.certs.${host}.group ];
  };
  security.acme.certs.${host}.reloadServices = [ "kanidm.service" ];

  services.nginx.virtualHosts.${host}.locations = {
    "/" = {
      proxyPass = "https://127.0.0.1:${toString port}";
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_ssl_name ${host};
        proxy_ssl_server_name on;
      '';
    };
    "= /pkg/override.css".alias = pkgs.writeText "kanidm-override.css" (builtins.readFile ./override.css);
    "= /pkg/fonts/InterVariable.ttf".alias = "${pkgs.inter}/share/fonts/truetype/InterVariable.ttf";
  };
}
