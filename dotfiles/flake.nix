{
  description = "My NixOS system configuration flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    lanzaboote.url = "github:nix-community/lanzaboote";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";

    fleet.url = "git+ssh://git@github.com/SeineEloquenz/fleet";
    fleet.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-db.url = "github:Mic92/nix-index-database";
    nix-index-db.inputs.nixpkgs.follows = "nixpkgs";

    idrac-6.url = "github:SeineEloquenz/idrac-6-nix";
    idrac-6.inputs.nixpkgs.follows = "nixpkgs";
    idrac-6.inputs.sops-nix.follows = "sops-nix";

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
    idrac-6,
    orchis-gtk,
    fleet
  }:
  let

    lib = nixpkgs.lib.extend(self: super: {
      mine = import ./lib { inherit inputs defaultModules; lib = self; };
    } // home-manager.lib);

    defaultModules = [
      sops-nix.nixosModules.sops
      lanzaboote.nixosModules.lanzaboote
      {
        home-manager.sharedModules = [
          sops-nix.homeManagerModules.sops
          idrac-6.homeManagerModules.idrac-6
          nix-index-db.homeModules.nix-index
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
    nixosConfigurations = {
      glados = lib.mine.mkSystem {
        hostname = "glados";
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

  };
}
