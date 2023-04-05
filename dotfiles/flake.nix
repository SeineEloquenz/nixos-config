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
    mkPkgs = system: import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };  
      overlays = [
        (import ./overlays/layan.nix)
        (import ./overlays/sublime-music.nix)
        (import ./pkgs { inputs = inputs; })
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
        # NixOS system-wide home-manager configuration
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
      # Our modules
      ./modules/system
      # Common Components
      ./system/common
    ];

    mkHome = { name, host }: {
      imports = [
        # Always included settings
        ./home/default.nix
        # Host specific settings
        ./hosts/${host}/home.nix
      ];
    };

    mkSystem = { name, system }: nixpkgs.lib.nixosSystem {
      inherit system lib;
      pkgs = mkPkgs system;
      modules = defaultModules ++ [
        ./hosts/${name}/configuration.nix
        ./hosts/${name}/hardware-configuration.nix
        {
          networking.hostName = name;
        }
        {
          home-manager.users.alexa = mkHome { name = "alexa"; host = name; };
        }
      ];
      specialArgs = { inherit inputs lib; };
    };
  in {
    pkgs64 = mkPkgs "x86_64-linux";

    nixosConfigurations = {
      mcggenesis = mkSystem { name = "mcggenesis"; system = "x86_64-linux"; };
      mcgpres = mkSystem { name = "mcgpres"; system = "x86_64-linux"; };
      mcgzen = mkSystem { name = "mcgzen"; system = "x86_64-linux"; };
      surface = mkSystem { name = "surface"; system = "x86_64-linux"; };
    };
  };
}
