{ lib
, inputs
, hostsInfo
, commonModules
, serverModules
, clientModules }:
let
  firstIpOctets = host: lib.take 3 (lib.splitString "." host);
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

  proxy = import ./proxy.nix;

  secretFile = name: builtins.path {
    name = "secret-${builtins.replaceStrings [ "@" "/" ] [ "-at-" "-" ] name}";
    path = ../secrets + "/${name}";
  };

  isIp = host: 4 == lib.length (lib.filter isInt (lib.splitString "." host));
  updateIp = newHost: host: lib.concatStringsSep "." (firstIpOctets host ++ [ (toString newHost) ]);

  toID = host: findFirstIndex (current: current.name == host) null hosts;
  privIp = host: "${hostsInfo.privSubnet}.${toString (toID host)}";

  hosts = lib.mapAttrsToList (name: value: value) hostsInfo.hosts;
  nixHosts = lib.filter (host: host.sv != "foreign") hosts;

  hostIp = host: hostsInfo.hosts.${host}.targetHost;
  hostSubnet = host: updateIp 0 hostsInfo.hosts.${host}.targetHost;
  hostGateway = host: updateIp 1 hostsInfo.hosts.${host}.targetHost;

  mkHost = spec: if spec.class == "server" then mkServer spec else mkPersonal spec;

  mkHome = { username, hostname, stateVersion }: {
    imports = [
      (import ../home/default.nix { inherit username stateVersion; })
      ../hosts/${hostname}/users/${username}.nix
    ];
  };

  mkPersonal = { name, class ? "desktop", system ? "x86_64-linux", users, tags ? [], sv, ... }:
  let
    mkUserConfigs = config: lib.listToAttrs (map (username: { name = username; value = (import ../users/${username}.nix { inherit config lib; }); }) users);
    hmConfigs = lib.listToAttrs (map (username: { name = username; value = mkHome { inherit username; hostname = name; stateVersion = sv; }; }) users);
  in lib.nixosSystem {
    inherit lib;
    modules = commonModules ++ clientModules ++ [
      ../hosts/${name}/configuration.nix
      ../hosts/${name}/hardware-configuration.nix
      {
        deployment = {
          allowLocalDeployment = true;
          targetHost = null;
          tags = [ class ] ++ tags;
        };
      }
      ({ config, ... }: {
        deviceClass = class;
        system.stateVersion = sv;
        networking.hostName = name;
        home-manager.users = hmConfigs;
        users.users = mkUserConfigs config;
        nixpkgs.hostPlatform = system;
      })
    ];
    extraModules = [
      inputs.colmena.nixosModules.deploymentOptions
    ];
    specialArgs = { inherit inputs lib; };
  };

  mkServer =
  { name
  , class ? "server"
  , diskSize ? 8192
  , cache ? true
  , services ? []
  , targetUser ? "alexa"
  , targetHost
  , tags ? []
  , system ? "x86_64-linux"
  , hwProfile ? ../profiles/vm
  , sv
  , ... }: lib.nixosSystem {
    inherit lib;
    modules = commonModules ++ serverModules ++ services ++ [
      hwProfile
      {
        deployment = {
          targetUser = targetUser;
          targetHost = targetHost;
          tags = [ class ] ++ tags;
        };
      }

      {
        virtualisation = {
          inherit diskSize;
        };
      }

      (let
        subnetCache = hostsInfo.subnetCaches."${hostSubnet name}";
        subnetCachePriority = 30;
        upstream = [
          "https://seineeloquenz.cachix.org?priority=41"
        ];
      in {
        nix.settings.substituters = (if cache then [ "${subnetCache}?priority=${toString subnetCachePriority}" ] else []) ++ upstream;
        nix.settings.fallback = true;
        networking.hostName = name;
        system.stateVersion = sv;
        deviceClass = "server";
        nixpkgs.hostPlatform = system;
      })
    ];
    extraModules = [
      inputs.colmena.nixosModules.deploymentOptions
    ];
    specialArgs = { inherit inputs lib hostsInfo; };
  };
}
