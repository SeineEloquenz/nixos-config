{ lib, fleetInfo }:
let
  firstIpOctets = host: lib.take 3 (lib.splitString "."  host);
in
rec {
  mkKeyFile = secret: "/home/${fleetInfo.deployingUser}/.fleet/secrets/${secret}";

  updateIp = newHost: host: lib.concatStringsSep "." (firstIpOctets host ++ [ (toString newHost) ]);

  hostIp = host: fleetInfo.hosts.${host}.targetHost;
  hostSubnet = host: updateIp 0 fleetInfo.hosts.${host}.targetHost;
  hostGateway = host: updateIp 1 fleetInfo.hosts.${host}.targetHost;
}
