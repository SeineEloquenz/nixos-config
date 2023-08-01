{ lib, fleetInfo }:
let
  firstIpOctets = host: lib.take 3 (lib.splitString "."  host);
  replaceLastOctet = newHost: host: lib.concatStringsSep "." (firstIpOctets host ++ [ (toString newHost) ]);
in
rec {
  mkKeyFile = secret: "/home/${fleetInfo.deployingUser}/.fleet/secrets/${secret}";
  hostIp = host: fleetInfo.hosts.${host}.targetHost;
  hostSubnet = host: replaceLastOctet 0 fleetInfo.hosts.${host}.targetHost;
  hostGateway = host: replaceLastOctet 1 fleetInfo.hosts.${host}.targetHost;
}
