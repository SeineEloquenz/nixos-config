{
  description = "Unified NixOS configuration (personal machines + fleet servers)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    lanzaboote.url = "github:nix-community/lanzaboote";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-db.url = "github:Mic92/nix-index-database";
    nix-index-db.inputs.nixpkgs.follows = "nixpkgs";

    orchis-gtk.url = "github:vinceliuice/Orchis-theme";
    orchis-gtk.flake = false;

    colmena.url = "github:nix-community/colmena";
    colmena.inputs.nixpkgs.follows = "nixpkgs";

    quits.url = "github:SeineEloquenz/quits";
    quits.inputs.nixpkgs.follows = "nixpkgs";

    quits-web.url = "github:SeineEloquenz/quits/web";
    quits-web.flake = false;

    dyndns-nc.url = "github:SeineEloquenz/dyndns-nc-nix";
    dyndns-nc.inputs.nixpkgs.follows = "nixpkgs";

    nixos-mail.url = "gitlab:simple-nixos-mailserver/nixos-mailserver";
    nixos-mail.inputs.nixpkgs.follows = "nixpkgs";

    homepage.url = "git+https://github.com/SeineEloquenz/homepage?submodules=1";
    homepage.inputs.nixpkgs.follows = "nixpkgs";

    justshop.url = "github:SeineEloquenz/justshop";
    justshop.inputs.nixpkgs.follows = "nixpkgs";

    navidrome-dl.url = "github:SeineEloquenz/navidrome/dl";
    navidrome-dl.inputs.nixpkgs.follows = "nixpkgs";

    idrac-kvm.url = "github:SeineEloquenz/idrac-6-rs";
    idrac-kvm.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{ self, nixpkgs, home-manager, colmena, navidrome-dl, ... }:
    let
      system = "x86_64-linux";

      pkgsOverlay = import ./pkgs { inherit lib inputs; };

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ pkgsOverlay navidrome-dl.overlays.default ];
      };

      fleetInfo = import ./fleet.nix { inherit lib; };

      foreignModules = [
        inputs.quits.nixosModules.quits-server
        inputs.quits.nixosModules.quits-web
        inputs.dyndns-nc.nixosModules.default
        inputs.justshop.nixosModules.default
        inputs.nixos-mail.nixosModules.default
        inputs.idrac-kvm.nixosModules.web
        inputs.sops-nix.nixosModules.sops
      ];

      defaultModules = [
        inputs.sops-nix.nixosModules.sops
        inputs.lanzaboote.nixosModules.lanzaboote
        {
          home-manager.sharedModules = [
            inputs.sops-nix.homeManagerModules.sops
            inputs.nix-index-db.homeModules.nix-index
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

      lib = nixpkgs.lib.extend (
        self: super:
        let
          mine = import ./lib {
            lib = self;
            inherit inputs defaultModules pkgs fleetInfo foreignModules;
          };
        in
        {
          inherit mine;
          fleet = mine; # transitional alias until fleet code is renamed to lib.mine
        }
        // home-manager.lib
      );

      forAllSystems = lib.genAttrs [ "x86_64-linux" "aarch64-linux" ];

      personalHosts = {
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

      serverHosts = lib.mapAttrs (name: value: lib.mine.mkHost value)
        (lib.filterAttrs (name: value: value.sv != "foreign") fleetInfo.hosts);
    in
    {
      nixosConfigurations = personalHosts // serverHosts;

      colmenaHive = colmena.lib.makeHive ({
        meta = {
          description = "Fleet";
          nodeNixpkgs = builtins.mapAttrs (name: value: value.pkgs) serverHosts;
          nodeSpecialArgs = builtins.mapAttrs (name: value: value._module.specialArgs) serverHosts;
          nixpkgs = pkgs;
        };
      } // builtins.mapAttrs (name: value: { imports = value._module.args.modules; }) serverHosts);

      fleet = fleetInfo;

      packages.${system} =
        {
          colmena = colmena.packages.${system}.colmena;
          deploy-proxmox = pkgs.callPackage ./tools/deploy-proxmox.nix { inherit fleetInfo; };
        }
        // lib.filterAttrs (_: lib.isDerivation) (pkgsOverlay pkgs pkgs);

      devShells.${system}.default = pkgs.mkShell {
        buildInputs = with pkgs; [ sops age ssh-to-age colmena ];
      };
    };
}
