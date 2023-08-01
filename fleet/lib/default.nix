{ lib, fleetInfo }:
rec {
  mkKeyFile = secret: "/home/${fleetInfo.deployingUser}/.fleet/secrets/${secret}";
  hostIp = host: fleetInfo.hosts.${host}.targetHost;
  hostGateway = host: lib.concatStringsSep "." ((lib.take 3 (lib.splitString "."  fleetInfo.hosts.${host}.targetHost)) ++ [ "1" ]);
}
