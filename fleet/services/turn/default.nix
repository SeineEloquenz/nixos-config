{ realm }:

{ lib, ... }:
{
  deployment.keys."coturn-static-secret" = {
    name = "coturn-static-secret";
    destDir = "/etc";
    user = "turnserver";
    group = "turnserver";
    keyFile = lib.fleet.mkKeyFile "coturn-static-secret";
  };

  services.coturn = {
    enable = true;
    realm = realm;
    use-auth-secret = true;
    static-auth-secret-file = "/etc/coturn-static-secret";
    extraConfig = ''
      fingerprint
      stale-nonce
      no-multicast-peers
    '';
  };
}
