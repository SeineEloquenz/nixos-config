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

    orchis-gtk.url = "github:vinceliuice/Orchis-theme";
    orchis-gtk.flake = false;
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      sops-nix,
      home-manager,
      lanzaboote,
      nix-index-db,
      orchis-gtk,
      fleet,
    }:
    let

      lib = nixpkgs.lib.extend (
        self: super:
        {
          mine = import ./lib {
            inherit inputs defaultModules;
            lib = self;
          };
        }
        // home-manager.lib
      );

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = lib.genAttrs systems;

      pkgsOverlay = import ./pkgs { inherit lib inputs; };

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ pkgsOverlay ];
        };

      defaultModules = [
        sops-nix.nixosModules.sops
        lanzaboote.nixosModules.lanzaboote
        {
          home-manager.sharedModules = [
            sops-nix.homeManagerModules.sops
            nix-index-db.homeModules.nix-index
            ./modules/home
          ];
        }
        home-manager.nixosModules.home-manager
        {
          home-manager.backupFileExtension = "hm-backup";
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = { inherit inputs lib; };
        }
        ./modules/system
        ./system
      ];
    in
    {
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

      # Expose every derivation the overlay adds as a flake package. Non-derivation
      # outputs (e.g. orchis-gtk, an attrset of variants) are filtered out so
      # `nix flake check` stays happy. New packages in ./pkgs appear automatically.
      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        lib.filterAttrs (_: lib.isDerivation) (pkgsOverlay pkgs pkgs)
      );

    };
}
