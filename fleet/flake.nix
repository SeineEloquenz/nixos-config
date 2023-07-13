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
      hosts = {
        cloud = {
          name = "cloud";
          services = [ (import ./services/nextcloud { rproxy = lib.fleet.hostIp "rproxy"; }) ];
          targetHost = "192.168.178.253";
          tags = [ "public" "stateful" ];
          sv = "23.05";
        };

        dns = let ip = "192.168.178.24"; in {
          name = "dns";
          services = [
            (import ./services/dns {
              ip = ip;
              domain = "internal.mondcarion.group";
              subnet = "192.168.178";
              routing = {
                bridge = 59;
                climate = 27;
                cloud = 253;
                core = 1;
                dns = 24;
                docker = 120;
                fancontrol-0 = 103;
                freeepic = 251;
                gate = 100;
                ha = 31;
                idrac-0 = 61;
                matrix = 124;
                mcgmobile = 32;
                navidrome = 254;
                nix-cache = 250;
                pc = 20;
                phone = 25;
                print = 28;
                "rack-0.pve" = 62;
                switch = 60;
                vault = 252;
                zenbook = 21;
              };
              allowedSubnets = [ "10.100.0" ];
            })
            ./services/dyndns
            (import ./services/wireguard { interface = "enu1u1u1"; port = 51820; subnet = "10.100.0"; })
          ];
          targetHost = ip;
          tags = [ "infra" ];
          system = "aarch64-linux";
          hwProfile = ./profiles/raspi3b;
          sv = "23.05";
        };      

        freeepic = {
          name = "freeepic";
          services = [ ./services/freeepic ];
          targetHost = "192.168.178.251";
          sv = "23.05";
        };

        hass = {
          name = "hass";
          targetHost = "192.168.178.31";
          sv = "foreign";
        };

        matrix = {
          name = "matrix";
          services = [ ./services/matrix ];
          targetHost = "192.168.178.249";
          tags = [ "public" "stateful" ];
          sv = "23.05";
        };

        matrix-old = {
          name = "matrix-old";
          targetHost = "192.68.178.124";
          sv = "foreign";
        };

        navidrome = {
          name = "navidrome";
          services = [ ./services/navidrome ];
          targetHost = "192.168.178.254";
          tags = [ "public" "stateful" ];
          sv = "23.05";
        };

        nix-cache = {
          name = "nix-cache";
          services = [ ./services/nix-cache ];
          targetHost = "192.168.178.250";
          tags = [ "infra" ];
          sv = "23.05";
        };

        rproxy = {
          name = "rproxy";
          services = [ ./services/rproxy ];
          targetHost = "192.168.178.128";
          tags = [ "infra" "public" ];
          sv = "23.05";
        };

        vault = {
          name = "vault";
          services = [ ./services/vaultwarden ];
          targetHost = "192.168.178.252";
          tags = [ "public" "stateful" ];
          sv = "23.05";
        };
      };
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

    nixosConfigurations = lib.mapAttrs (name: value: mkHost value) (lib.filterAttrs (name: value: value.sv != "foreign") fleetInfo.hosts);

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
