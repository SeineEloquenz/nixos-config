{
  description = "My NixOS system configuration flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";
    sops-nix.inputs.nixpkgs-stable.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    lanzaboote.url = "github:nix-community/lanzaboote/v0.4.1";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-db.url = "github:Mic92/nix-index-database";
    nix-index-db.inputs.nixpkgs.follows = "nixpkgs";

    juso-motion-template.url = "github:SeineEloquenz/juso-motion-template";
    juso-motion-template.inputs.nixpkgs.follows = "nixpkgs";

    idrac-6.url = "github:SeineEloquenz/idrac-6-nix";
    idrac-6.inputs.nixpkgs.follows = "nixpkgs";
    idrac-6.inputs.sops-nix.follows = "sops-nix";

    java-mission-control.url = "github:SeineEloquenz/java-mission-control-nix";
    java-mission-control.inputs.nixpkgs.follows = "nixpkgs";

    orchis-gtk.url = "github:vinceliuice/Orchis-theme";
    orchis-gtk.flake = false;
  };

  outputs = inputs@{
    self,
    nixpkgs,
    sops-nix,
    home-manager,
    lanzaboote,
    nix-index-db,
    juso-motion-template,
    idrac-6,
    java-mission-control,
    orchis-gtk,
  }:
  let

  forAllSystems = lib.genAttrs lib.systems.flakeExposed;

    mkUnstable = system: import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
        android_sdk.accept_license = true;
      };  
      overlays = lib.mapAttrsToList (n: v: v) (import ./overlays) ++ [
        (import ./pkgs { inherit lib; inputs = inputs; })
        (self: super:  {
          juso-motion-template = juso-motion-template.packages.${system}.default;
          java-mission-control = java-mission-control.packages.${system}.default;
        })
      ];
    };

    lib = nixpkgs.lib.extend(self: super: {
      mine = import ./lib { inherit inputs mkUnstable defaultModules; lib = self; };
    } // home-manager.lib);

    defaultModules = [
      sops-nix.nixosModules.sops
      lanzaboote.nixosModules.lanzaboote
      {
        home-manager.sharedModules = [
          sops-nix.homeManagerModules.sops
          idrac-6.homeManagerModules.idrac-6
          nix-index-db.hmModules.nix-index
          ./modules/home
        ];
      }
      home-manager.nixosModules.home-manager {
        home-manager.backupFileExtension = "hm-backup";
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = { inherit inputs lib; };
      }
      ./modules/system
      ./system
    ];
  in {
    legacyPackages = forAllSystems (system: mkUnstable system);

    nixosConfigurations = {
      mcgpres = lib.mine.mkSystem {
        hostname = "mcgpres";
        users = [ "alexa" ];
        stateVersion = "22.11";
      };
      y7 = lib.mine.mkSystem {
        hostname = "y7";
        users = [ "alexa" ];
        deviceClass = "mobile";
        stateVersion = "23.05";
      };
    };

    devShells = forAllSystems (system: (mkUnstable system).callPackage ./shells.nix {});
  };
}
