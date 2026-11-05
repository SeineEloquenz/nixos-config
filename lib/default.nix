{ lib, hostsInfo }:
rec {

  importAll = dir: lib.filter (file: file != dir + "/default.nix" && lib.hasSuffix ".nix" (toString file))
    (lib.filesystem.listFilesRecursive dir);

  dockerCompose = import ./docker-compose.nix lib;

  secretFile = name: builtins.path {
    name = "secret-${builtins.replaceStrings [ "@" "/" ] [ "-at-" "-" ] name}";
    path = ../secrets + "/${name}";
  };

  sso = rec {
    url = "https://auth.eloque.nz";
    issuer = client: "${url}/oauth2/openid/${client}";
    only = hostsInfo.ssoOnly;
    secret = client: {
      sopsFile = secretFile "sso/${client}";
      format = "binary";
    };
  };

  hostIp = host: hostsInfo.hosts.${host}.targetHost;
}
