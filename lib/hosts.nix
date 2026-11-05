{ lib
, inputs
, hostsInfo
, commonModules
, serverModules
, clientModules
, pkgsFor }:
rec {

  mkHost = spec: if spec.class == "server" then mkServer spec else mkPersonal spec;

  mkHome = { username, hostname, stateVersion }: {
    imports = [
      (import ../home/default.nix { inherit username stateVersion; })
      ../hosts/${hostname}/users/${username}.nix
    ];
  };

  mkPersonal = { name, class ? "desktop", system ? "x86_64-linux", users, sv, ... }:
  let
    mkUserConfigs = config: lib.listToAttrs (map (username: { name = username; value = (import ../users/${username}.nix { inherit config lib; }); }) users);
    hmConfigs = lib.listToAttrs (map (username: { name = username; value = mkHome { inherit username; hostname = name; stateVersion = sv; }; }) users);
  in lib.nixosSystem {
    inherit lib;
    modules = commonModules ++ clientModules ++ [
      ../hosts/${name}/configuration.nix
      ../hosts/${name}/hardware-configuration.nix
      ({ config, ... }: {
        deviceClass = class;
        system.stateVersion = sv;
        networking.hostName = name;
        home-manager.users = hmConfigs;
        users.users = mkUserConfigs config;
        nixpkgs.pkgs = pkgsFor.${system};
      })
    ];
    specialArgs = { inherit inputs lib hostsInfo; };
  };

  serverSpec =
  { name
  , cache ? true
  , services ? []
  , targetUser ? "alexa"
  , targetHost
  , tags ? []
  , system ? "x86_64-linux"
  , hwProfile ? ../profiles/vm
  , sv
  , ... }: {
    pkgs = pkgsFor.${system};
    specialArgs = { inherit inputs lib hostsInfo; };
    modules = commonModules ++ serverModules ++ services ++ [
      hwProfile
      {
        deployment = {
          targetUser = targetUser;
          targetHost = targetHost;
          tags = tags;
        };
      }

      (let
        subnetCache = hostsInfo.subnetCaches."${lib.mine.hostSubnet name}";
        subnetCachePriority = 30;
      in {
        nix.settings.substituters = if cache then [ "${subnetCache}?priority=${toString subnetCachePriority}" ] else [];
        nix.settings.fallback = true;
        networking.hostName = name;
        system.stateVersion = sv;
        deviceClass = "server";
      })
    ];
  };

  mkServer = spec:
  let
    node = serverSpec spec;
  in lib.nixosSystem {
    inherit lib;
    inherit (node) specialArgs;
    modules = node.modules ++ [ { nixpkgs.pkgs = node.pkgs; } ];
    extraModules = [
      inputs.colmena.nixosModules.deploymentOptions
    ];
  };
}
