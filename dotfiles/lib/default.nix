{ lib
, inputs
, mkUnstable
, defaultModules }:
rec {
  mkSetting = default: lib.mkOption {
    type = lib.types.bool;
    default = default;
  };

  mkHome = { username, hostname, stateVersion, ... }: {
    imports = [
      (import ../home/default.nix { inherit username stateVersion; })
      ../hosts/${hostname}/users/${username}.nix
    ];
  };

  mkSystem = { hostname, system ? "x86_64-linux", users, deviceClass ? "desktop", stateVersion }:
  let
    mkUserConfigs = config: lib.listToAttrs (map (username: { name = username; value = (import ../users/${username}.nix { inherit config lib; }); }) users);
    hmConfigs   = lib.listToAttrs (map (username: { name = username; value = mkHome { inherit username hostname stateVersion; }; }) users);
  in lib.nixosSystem {
    inherit system lib;
    pkgs = mkUnstable system;
    modules = defaultModules ++ [
      ../hosts/${hostname}/configuration.nix
      ../hosts/${hostname}/hardware-configuration.nix
      ({ config, ... }: {
        inherit deviceClass;
        system.stateVersion = stateVersion;
        networking.hostName = hostname;
        home-manager.users = hmConfigs;
        users.users = mkUserConfigs config;
        nixpkgs.hostPlatform = system;
      })
    ];
    specialArgs = { inherit inputs lib; };
  };

  importAll = with lib;
    let
    # Recursively constructs an attrset of a given folder, recursing on directories, value of attrs is the filetype
      getDir = dir: mapAttrs
        (file: type: if type == "directory" then getDir "${dir}/${file}" else type)
        (builtins.readDir dir);

        # Collects all files of a directory as a list of strings of paths
        files = dir: collect isString (mapAttrsRecursive (path: type: concatStringsSep "/" path) (getDir dir));

        # Filters out directories that belong to home-manager, and don't end with .nix or are this file.
        # Also, make the strings absolute
    in with lib; dir: map
      (file: dir + "/${file}")
      (filter
        (file: file != "default.nix" && hasSuffix ".nix" file)
        (files dir));
}
