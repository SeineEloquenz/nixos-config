{ domain }:

{ config, lib, pkgs, hostsInfo, ... }:

let
  inherit (lib.mine) sso;

  httpPort = 3000;
  hostName = config.networking.hostName;      # "code"
  sshDomain = "${hostName}.${hostsInfo.internalDomain}"; # internal DNS -> LAN/VPN SSH

  exe = lib.getExe config.services.forgejo.package;
in
{
  sops.secrets.oidc-forgejo = sso.secret "forgejo" // { owner = "forgejo"; };

  services.forgejo = {
    enable = true;
    database.type = "sqlite3";

    settings = {
      server = {
        DOMAIN = "code.${domain}";
        ROOT_URL = "https://code.${domain}/";
        HTTP_ADDR = "127.0.0.1";
        HTTP_PORT = httpPort;

        # git-over-SSH via the host's own OpenSSH (LAN/VPN only)
        START_SSH_SERVER = false;
        SSH_DOMAIN = sshDomain;
        SSH_PORT = 22;
      };

      service = {
        ALLOW_ONLY_EXTERNAL_REGISTRATION = true;
        ENABLE_INTERNAL_SIGNIN = !sso.only;
        ENABLE_BASIC_AUTHENTICATION = false;
      };

      oauth2_client = {
        ENABLE_AUTO_REGISTRATION = true;
        ACCOUNT_LINKING = "auto";
      };

      session.COOKIE_SECURE = true;
    };
  };

  systemd.services.forgejo.preStart = lib.mkAfter ''
    args=(
      --name kanidm
      --provider openidConnect
      --key forgejo
      --secret "$(< ${config.sops.secrets.oidc-forgejo.path})"
      --auto-discover-url ${sso.issuer "forgejo"}/.well-known/openid-configuration
      --scopes openid --scopes email --scopes profile
    )
    id=$(${exe} admin auth list | ${pkgs.gawk}/bin/awk '$2 == "kanidm" { print $1 }')
    if [ -n "$id" ]; then
      ${exe} admin auth update-oauth --id "$id" "''${args[@]}"
    else
      ${exe} admin auth add-oauth "''${args[@]}"
    fi
  '';
}
