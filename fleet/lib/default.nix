{ lib, fleetInfo }:
rec {
  mkKeyFile = secret: "/home/${fleetInfo.deployingUser}/.fleet/secrets/${secret}";
  hostIp = host: fleetInfo.hosts.${host}.targetHost;
}
