{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-23.05";
    nixpkgsUnstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    colmena = {
      url = "github:zhaofengli/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-generators = {
      url = "github:nix-community/nixos-generators";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dell-fan-control = {
      url = "github:SeineEloquenz/dell-r710-fan-control-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    adLists = {
      url = "github:StevenBlack/hosts";
      flake = false;
    };

    dyndns-nc = {
      url = "github:SeineEloquenz/dyndns-nc-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    matrix-spotdl = {
      url = "gitlab:a-0/matrix-spotdl";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-mail = {
      url = "gitlab:simple-nixos-mailserver/nixos-mailserver";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  description = "Fleet Configuration";

  outputs = inputs@{ self, nixpkgs, nixpkgsUnstable, colmena, nixos-generators, dell-fan-control, adLists, dyndns-nc, matrix-spotdl, nixos-mail }:
  let

    mkPkgs = system: import nixpkgs {
      inherit system;
      config = { allowUnfree = true; };  
    };

    mkUnstable = system: import nixpkgsUnstable {
      inherit system;
      config = { allowUnfree = true; };
    };

    mkLib = import ./lib;
    lib = nixpkgs.lib.extend(self: super: {
      fleet = mkLib {
        lib = self;
        inherit fleetInfo;
      };
    });

    fleetInfo = import ./fleet.nix { inherit lib; };

    foreignModules = [
      dell-fan-control.nixosModules.default
      dyndns-nc.nixosModules.default
      matrix-spotdl.nixosModules.default
      nixos-mail.nixosModules.default
    ];

    mkHost =
    { name
    , services ? []
    , targetUser ? "alexa"
    , targetHost
    , tags ? []
    , tz ? "Europe/Berlin"
    , system ? "x86_64-linux"
    , hwProfile ? ./profiles/vm
    , sv
    }: nixpkgs.lib.nixosSystem {
      inherit system lib;
      pkgs = mkPkgs system;
      modules = foreignModules ++ services ++ [
        ./modules
        ./defaults
        hwProfile
        (import services/overlay { server = { name = "wg"; fqdn = "mondcarion.group"; }; subnet = fleetInfo.privSubnet; port = 51821; })
        {
          deployment = {
            targetUser = targetUser;
            targetHost = targetHost;
            tags = tags;
            buildOnTarget = system != "x86_64-linux";
          };
        }
        {
          imports = [ nixos-generators.nixosModules.all-formats ];
          formatConfigs.proxmox = { modulesPath, config, ... }: {
            imports = [ "${toString modulesPath}/virtualisation/proxmox-image.nix" ];
            proxmox.qemuConf = {
              name = name;
              # additionalSpace = "2048M"; # Only viable after 23.11
            };
          };
        }
        {
          networking.hostName = name;
          time.timeZone = tz;
          system.stateVersion = sv;
        }
      ];
      extraModules = [
        colmena.nixosModules.deploymentOptions
      ];
      specialArgs = { inherit inputs lib fleetInfo; pkgsUnstable = mkUnstable system; };
    };

    conf = self.nixosConfigurations;

  in
  {

    nixosConfigurations = with lib; let targetHosts = (lib.mapAttrsToList (name: value: value.targetHost) fleetInfo.hosts);
    in assert length targetHosts == length (unique targetHosts); lib.mapAttrs (name: value: mkHost value) (lib.filterAttrs (name: value: value.sv != "foreign") fleetInfo.hosts);

    colmena = {
      meta = {
        description = "Fleet Configuration";
        nixpkgs = mkPkgs "x86_64-linux";
        nodeNixpkgs = builtins.mapAttrs (name: value: value.pkgs) conf;
        nodeSpecialArgs = builtins.mapAttrs (name: value: value._module.specialArgs) conf;
      };
    } // builtins.mapAttrs (name: value: { imports = value._module.args.modules; }) conf;

    packages."x86_64-linux" = let pkgs = mkPkgs "x86_64-linux"; in {
      colmena = pkgs.colmena;
      deploy-proxmox = pkgs.callPackage ./tools/deploy-proxmox.nix { inherit fleetInfo; };
      gen-overlay-keys = pkgs.callPackage ./tools/gen-overlay-keys { inherit lib; };
      clean-overlay-keys = pkgs.callPackage ./tools/clean-overlay-keys { inherit lib; };
    };
  };
}
