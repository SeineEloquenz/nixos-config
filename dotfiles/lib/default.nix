{ lib
, inputs
, mkPkgs
, defaultModules }:
rec {
  mkSetting = default: lib.mkOption {
    type = lib.types.bool;
    default = default;
  };

  mkHome = { username, hostname, stateVersion, ... }: {
    imports = [
      (import ../home/default.nix { inherit stateVersion; })
      ../hosts/${hostname}/users/${username}.nix
    ];
  };

  mkSystem = { hostname, system ? "x86_64-linux", users, deviceClass ? "desktop", stateVersion }:
  let
    mkUserConfigs = config: lib.listToAttrs (map (username: { name = username; value = (import ../users/${username}.nix { inherit config; }); }) users);
    hmConfigs   = lib.listToAttrs (map (username: { name = username; value = mkHome { inherit username hostname stateVersion; }; }) users);
  in lib.nixosSystem {
    inherit system lib;
    pkgs = mkPkgs system;
    modules = defaultModules ++ [
      ../hosts/${hostname}/configuration.nix
      ../hosts/${hostname}/hardware-configuration.nix
      ({ config, ... }: {
        inherit deviceClass;
        system.stateVersion = stateVersion;
        networking.hostName = hostname;
        home-manager.users = hmConfigs;
        users.users = mkUserConfigs config;
      })
    ];
    specialArgs = { inherit inputs lib; };
  };
}
