{ lib
, inputs
, mkPkgs
, defaultModules }:
rec {
  mkSetting = default: lib.mkOption {
    type = lib.types.bool;
    default = default;
  };

  mkHome = { username, hostname, ... }: {
    imports = [
      ../home/default.nix
      ../hosts/${hostname}/users/${username}.nix
    ];
  };

  mkSystem = { hostname, system ? "x86_64-linux", users, deviceClass ? "desktop" }:
  let
    mkUserConfigs = config: lib.listToAttrs (map (username: { name = username; value = (import ../users/${username}.nix { inherit config; }); }) users);
    hmConfigs   = lib.listToAttrs (map (username: { name = username; value = mkHome { inherit username hostname; }; }) users);
  in lib.nixosSystem {
    inherit system lib;
    pkgs = mkPkgs system;
    modules = defaultModules ++ [
      ../hosts/${hostname}/configuration.nix
      ../hosts/${hostname}/hardware-configuration.nix
      ({ config, ... }: {
        deviceClass = deviceClass;
        networking.hostName = hostname;
        home-manager.users = hmConfigs;
        users.users = mkUserConfigs config;
      })
    ];
    specialArgs = { inherit inputs lib; };
  };
}
