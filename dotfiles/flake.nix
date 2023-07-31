{
  description = "My NixOS system configuration flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-stable.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-db = {
      url = "github:Mic92/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    juso-motion-template = {
      url = "github:SeineEloquenz/juso-motion-template";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    idrac-6 = {
      url = "github:SeineEloquenz/idrac-6-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.sops-nix.follows = "sops-nix";
    };
    java-mission-control = {
      url = "github:SeineEloquenz/java-mission-control-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    asus-fan-control = {
      url = "github:SeineEloquenz/asus-fan-control-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    orchis-gtk = {
      url = "github:vinceliuice/Orchis-theme";
      flake = false;
    };
  };

  outputs = inputs@{ self, nixpkgs, sops-nix, home-manager, nix-index-db, juso-motion-template, idrac-6, java-mission-control, asus-fan-control, orchis-gtk }:
  let

  forAllSystems = lib.genAttrs lib.systems.flakeExposed;

    mkPkgs = system: import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };  
      overlays = [
        (import ./overlays/layan.nix)
        (import ./overlays/nextcloud-client.nix)
        (import ./overlays/steam.nix)
        (import ./pkgs { inherit lib; inputs = inputs; })
        ( self: super:  {
          juso-motion-template = juso-motion-template.packages.${system}.default;
          java-mission-control = java-mission-control.packages.${system}.default;
        })
      ];
    };

    mkLib = import ./lib;

    lib = nixpkgs.lib.extend(self: super: {
      mine = mkLib { lib = self; };
    } // home-manager.lib);

    defaultModules = [
      sops-nix.nixosModules.sops
      {
        home-manager.sharedModules = [
          sops-nix.homeManagerModules.sops
          idrac-6.homeManagerModules.idrac-6
          ./modules/home
        ];
      }
      asus-fan-control.nixosModules.asus-fan-control
      home-manager.nixosModules.home-manager {
        home-manager.backupFileExtension = "hm-backup";
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = { inherit inputs lib; };
      }
      ./modules/system
      ./system/common
    ];

    mkHome = { username, hostname }: {
      imports = [
        ./home/default.nix
        ./hosts/${hostname}/users/${username}.nix
      ];
    };

    mkSystem = { hostname, system ? "x86_64-linux", users, deviceClass ? "desktop" }:
    let
      userConfigs = lib.listToAttrs (map (username: { name = username; value = (import ./users/${username}.nix); }) users);
      hmConfigs   = lib.listToAttrs (map (username: { name = username; value = mkHome { inherit username hostname; }; }) users);
    in nixpkgs.lib.nixosSystem {
      inherit system lib;
      pkgs = mkPkgs system;
      modules = defaultModules ++ [
        ./hosts/${hostname}/configuration.nix
        ./hosts/${hostname}/hardware-configuration.nix
        {
          deviceClass = deviceClass;
          networking.hostName = hostname;
          home-manager.users = hmConfigs;
          users.users = userConfigs;
        }
      ];
      specialArgs = { inherit inputs lib; };
    };
  in {
    legacyPackages = forAllSystems (system: mkPkgs system);

    nixosConfigurations = {
      mcggenesis = mkSystem {
        hostname = "mcggenesis";
        users = [ "alexa" ];
      };
      mcgpres = mkSystem {
        hostname = "mcgpres";
        users = [ "alexa" ];
      };
      mcgzen = mkSystem {
        hostname = "mcgzen";
        users = [ "alexa" ];
        deviceClass = "mobile";
      };
      surface = mkSystem {
        hostname = "surface";
        users = [ "alexa" ];
        deviceClass = "mobile";
      };
      y7 = mkSystem {
        hostname = "y7";
        users = [ "alexa" ];
        deviceClass = "mobile";
      };
    };
  };
}
