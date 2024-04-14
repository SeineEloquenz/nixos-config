{ domain }:
{ ... }:
let
  port = 8080;
in
{
  networking.firewall.allowedTCPPorts = [ port ];

  services.keycloak = {
    enable = true;

    settings = {
      hostname = "auth.${domain}";
      http-port = port;
      proxy = "edge";
    };
  };
}
