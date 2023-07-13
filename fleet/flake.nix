{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-23.05";
    colmena = {
      url = "github:zhaofengli/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dyndns-nc = {
      url = "github:SeineEloquenz/dyndns-nc-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    matrix-spotdl = {
      url = "gitlab:a-0/matrix-spotdl";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  description = "Fleet Configuration";

  outputs = inputs@{ self, nixpkgs, colmena, dyndns-nc, matrix-spotdl }:
  let

    mkPkgs = system: import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };  
    };

    mkLib = import ./lib;
    lib = nixpkgs.lib.extend(self: super: {
      fleet = mkLib {
        lib = self;
        inherit fleetInfo;
      };
    });

    fleetInfo = {
      deployingUser = "alexa";
    };

    foreignModules = [
      dyndns-nc.nixosModules.default
      matrix-spotdl.nixosModules.default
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
        {
          deployment = {
            targetUser = targetUser;
            targetHost = targetHost;
            tags = tags;
            buildOnTarget = true;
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
      specialArgs = { inherit inputs lib fleetInfo; };
    };

    conf = self.nixosConfigurations;

  in
  {

    nixosConfigurations = {
      cloud = mkHost {
        name = "cloud";
        services = [ ./services/nextcloud ];
        targetHost = "192.168.178.253";
        tags = [ "public" "stateful" ];
        sv = "23.05";
      };

      dns = mkHost {
        name = "dns";
        services = [ ./services/dns ./services/dyndns ./services/wireguard ];
        targetHost = "192.168.178.24";
        tags = [ "infra" ];
        system = "aarch64-linux";
        hwProfile = ./profiles/raspi3b;
        sv = "23.05";
      };      

      freeepic = mkHost {
        name = "freeepic";
        services = [ ./services/freeepic ];
        targetHost = "192.168.178.251";
        sv = "23.05";
      };

      matrix = mkHost {
        name = "matrix";
        services = [ ./services/matrix ];
        targetHost = "192.168.178.249";
        tags = [ "public" "stateful" ];
        sv = "23.05";
      };

      navidrome = mkHost {
        name = "navidrome";
        services = [ ./services/navidrome ];
        targetHost = "192.168.178.254";
        tags = [ "public" "stateful" ];
        sv = "23.05";
      };

      nix-cache = mkHost {
        name = "nix-cache";
        services = [ ./services/nix-cache ];
        targetHost = "192.168.178.250";
        tags = [ "infra" ];
        sv = "23.05";
      };

      rproxy = mkHost {
        name = "rproxy";
        services = [ ./services/rproxy ];
        targetHost = "192.168.178.128";
        tags = [ "infra" "public" ];
        sv = "23.05";
      };

      vault = mkHost {
        name = "vault";
        services = [ ./services/vaultwarden ];
        targetHost = "192.168.178.252";
        tags = [ "public" "stateful" ];
        sv = "23.05";
      };
    };

    colmena = {
      meta = {
        description = "Fleet Configuration";
        nixpkgs = mkPkgs "x86_64-linux";
        nodeNixpkgs = builtins.mapAttrs (name: value: value.pkgs) conf;
        nodeSpecialArgs = builtins.mapAttrs (name: value: value._module.specialArgs) conf;
      };
    } // builtins.mapAttrs (name: value: { imports = value._module.args.modules; }) conf;

    packages."x86_64-linux".default = (mkPkgs "x86_64-linux").colmena;
  };
}
