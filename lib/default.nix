{ lib, hostsInfo }:
rec {

  importAll = with lib;
    let
      getDir = dir: mapAttrs
        (file: type: if type == "directory" then getDir "${dir}/${file}" else type)
        (builtins.readDir dir);
      files = dir: collect isString (mapAttrsRecursive (path: type: concatStringsSep "/" path) (getDir dir));
    in dir: map
      (file: dir + "/${file}")
      (filter
        (file: file != "default.nix" && hasSuffix ".nix" file)
        (files dir));


  dockerCompose = import ./docker-compose.nix lib;

  secretFile = name: builtins.path {
    name = "secret-${builtins.replaceStrings [ "@" "/" ] [ "-at-" "-" ] name}";
    path = ../secrets + "/${name}";
  };

  isIp = host: builtins.match "[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+" host != null;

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
  hostSubnet = host: lib.concatStringsSep "." (lib.take 3 (lib.splitString "." (hostIp host)) ++ [ "0" ]);
}
