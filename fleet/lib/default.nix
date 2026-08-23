{ lib
, pkgs
, inputs
, foreignModules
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
  proxy = import ./proxy.nix;

  secretFile = name: builtins.path {
    name = "secret-${builtins.replaceStrings [ "@" "/" ] [ "-at-" "-" ] name}";
    path = ../secrets + "/${name}";
  };

  isIp = host: 4 == lib.length (lib.filter isInt (lib.splitString "." host));
  updateIp = newHost: host: lib.concatStringsSep "." (firstIpOctets host ++ [ (toString newHost) ]);

  toID = host: findFirstIndex (current: current.name == host) null hosts;
  privIp = host: "${fleetInfo.privSubnet}.${toString (toID host)}";

  hosts = lib.mapAttrsToList (name: value: value) fleetInfo.hosts;
  nixHosts = lib.filter (host: host.sv != "foreign") hosts;
  
  hostIp = host: fleetInfo.hosts.${host}.targetHost;
  hostSubnet = host: updateIp 0 fleetInfo.hosts.${host}.targetHost;
  hostGateway = host: updateIp 1 fleetInfo.hosts.${host}.targetHost;

  mkHost =
  { name
  , diskSize ? 8192
  , cache ? true
  , services ? []
  , targetUser ? "alexa"
  , targetHost
  , tags ? []
  , tz ? "Europe/Berlin"
  , system ? "x86_64-linux"
  , hwProfile ? ../profiles/vm
  , sv
  , ... }: lib.nixosSystem {
    inherit system pkgs lib;
    modules = foreignModules ++ services ++ [
      ../modules
      ../defaults
      hwProfile
      {
        deployment = {
          targetUser = targetUser;
          targetHost = targetHost;
          tags = tags;
        };
      }

      {
        virtualisation = {
          inherit diskSize;
        };
      }

      (let
        subnetCache = fleetInfo.subnetCaches."${hostSubnet name}";
        subnetCachePriority = 30;
        upstream = [
          "https://seineeloquenz.cachix.org?priority=41"
        ];
      in {
        nix.settings.substituters = (if cache then [ "${subnetCache}?priority=${toString subnetCachePriority}" ] else []) ++ upstream;
        nix.settings.fallback = true;
        networking.hostName = name;
        time.timeZone = tz;
        system.stateVersion = sv;
      })
    ];
    extraModules = [
      inputs.colmena.nixosModules.deploymentOptions
    ];
    specialArgs = { inherit inputs lib fleetInfo; };
  };
}
