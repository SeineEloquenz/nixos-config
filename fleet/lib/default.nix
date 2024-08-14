{ lib
, fleetInfo }:
let
  firstIpOctets = host: lib.take 3 (lib.splitString "."  host);
  isInt = string: lib.all (c: lib.hasInfix c "0123456789") (lib.stringToCharacters string);

  findFirstIndex = pred: default: list:
    let
      resultIndex = lib.foldl' (index: el:
        if index < 0 then
          if pred el then
            - index - 1
          else
            index - 1
        else
          index
      ) (-1) list;
    in
    if resultIndex < 0 then
      default
    else
      resultIndex;

in rec {
  mkKey = secret: [ "keepassxc-cli" "show" "--key-file" "${fleetInfo.keyPath}" "--no-password" "--attributes" "notes" "${fleetInfo.secretDb}" "${secret}" ];

  isIp = host: 4 == lib.length (lib.filter isInt (lib.splitString "." host));
  updateIp = newHost: host: lib.concatStringsSep "." (firstIpOctets host ++ [ (toString newHost) ]);

  toID = host: findFirstIndex (current: current.name == host) null hosts;
  privIp = host: "${fleetInfo.privSubnet}.${toString (toID host)}";

  hosts = lib.mapAttrsToList (name: value: value) fleetInfo.hosts;
  nixHosts = lib.filter (host: host.sv != "foreign") hosts;
  
  hostIp = host: fleetInfo.hosts.${host}.targetHost;
  hostSubnet = host: updateIp 0 fleetInfo.hosts.${host}.targetHost;
  hostGateway = host: updateIp 1 fleetInfo.hosts.${host}.targetHost;
}
