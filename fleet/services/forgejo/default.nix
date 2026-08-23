{ domain }:

{ config, lib, pkgs, ... }:

let
  httpPort = 3000;
  hostName = config.networking.hostName;      # "code"
  sshDomain = "${hostName}.i.eloque.nz";       # internal DNS -> LAN/VPN SSH
in
{
  networking.firewall.allowedTCPPorts = [ httpPort ];

  services.forgejo = {
    enable = true;
    database.type = "sqlite3";

    settings = {
      server = {
        DOMAIN = "code.${domain}";
        ROOT_URL = "https://code.${domain}/";
        HTTP_ADDR = "0.0.0.0";
        HTTP_PORT = httpPort;

        # git-over-SSH via the host's own OpenSSH (LAN/VPN only)
        START_SSH_SERVER = false;
        SSH_DOMAIN = sshDomain;
        SSH_PORT = 22;
      };

      service.DISABLE_REGISTRATION = true;

      session.COOKIE_SECURE = true;
    };
  };
}
