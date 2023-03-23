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
  };

  outputs = inputs@{ self, nixpkgs, sops-nix, home-manager, nix-index-db, juso-motion-template, idrac-6, java-mission-control, asus-fan-control }:
  let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };  
      overlays = [
        (import ./overlays/layan.nix)
        (import ./overlays/sublime-music.nix)
        (import ./pkgs)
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
          ./modules/home/apps
          ./modules/home/config
          ./modules/home/gaming
          ./modules/home/kubernetes.nix
          ./modules/home/nextcloud.nix
          ./modules/home/prismlauncher.nix
          ./modules/home/nix-index
          ./modules/home/ssh-keys.nix
          ./modules/home/theming.nix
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
      ./modules/system/gaming
      ./modules/system/gnome
      ./modules/system/graphics
      ./modules/system/networks.nix
      ./modules/system/theming.nix
      # Our packages
      # Common Components
      ./system/common
    ];

    mkHome = name: system: {
      imports = [
        # Always included settings
        ./home/default.nix
        # Host specific settings
        ./hosts/${system}/home.nix
      ];
    };

    mkSystem = name: nixpkgs.lib.nixosSystem {
      inherit system pkgs lib;
      modules = defaultModules ++ [
        ./hosts/${name}/configuration.nix
        ./hosts/${name}/hardware-configuration.nix
        {
          networking.hostName = name;
        }
        {
          home-manager.users.alexa = mkHome "alexa" name;
        }
      ];
      specialArgs = { inherit inputs lib; };
    };
  in {
    pkgs = pkgs;

    nixosConfigurations = {
      mcggenesis = mkSystem "mcggenesis";
      mcgpres = mkSystem "mcgpres";
      mcgzen = mkSystem "mcgzen";
      surface = mkSystem "surface";
    };
  };
}
