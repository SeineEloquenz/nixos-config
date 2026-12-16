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
    lanzaboote.inputs.pre-commit.follows = "nixos-mail/git-hooks";

    nix-index-db.url = "github:Mic92/nix-index-database";
    nix-index-db.inputs.nixpkgs.follows = "nixpkgs";

    neotinea.url = "github:SeineEloquenz/neotinea";
    neotinea.inputs.nixpkgs.follows = "nixpkgs";

    nc-sync.url = "github:SeineEloquenz/nc-sync";
    nc-sync.inputs.nixpkgs.follows = "nixpkgs";

    quits.url = "github:SeineEloquenz/quits";
    quits.inputs.nixpkgs.follows = "nixpkgs";
    quits.inputs.rust-overlay.follows = "lanzaboote/rust-overlay";

    quits-web.url = "github:SeineEloquenz/quits/web";
    quits-web.flake = false;

    # larp's source, a snapshot of larpcity/larp at 2b581cc (upstream was blocked
    # on GitHub on 2026-12-16). Over SSH with the key of whoever evaluates this
    # flake; nothing inside a build needs it, the tree is a plain input.
    larp-src.url = "git+ssh://forgejo@code.i.eloque.nz/SeineEloquenz/larp.git";
    larp-src.flake = false;

    nixos-mail.url = "gitlab:simple-nixos-mailserver/nixos-mailserver";
    nixos-mail.inputs.nixpkgs.follows = "nixpkgs";

    homepage.url = "git+https://github.com/SeineEloquenz/homepage";
    homepage.inputs.nixpkgs.follows = "nixpkgs";

    justshop.url = "github:SeineEloquenz/justshop";
    justshop.inputs.nixpkgs.follows = "nixpkgs";

    open-road-incidents.url = "github:SeineEloquenz/open-road-incidents";
    open-road-incidents.inputs.nixpkgs.follows = "nixpkgs";

    open-fuel-prices.url = "github:SeineEloquenz/open-fuel-prices";
    open-fuel-prices.inputs.nixpkgs.follows = "nixpkgs";

    navidrome-dl.url = "github:SeineEloquenz/navidrome/dl";
    navidrome-dl.inputs.nixpkgs.follows = "nixpkgs";

    terranix.url = "github:terranix/terranix";
    terranix.inputs.nixpkgs.follows = "nixpkgs";

    idrac-kvm.url = "github:SeineEloquenz/idrac-6-rs";
    idrac-kvm.inputs.nixpkgs.follows = "nixpkgs";

    trackinsight-proxy.url = "github:SeineEloquenz/trackinsight-proxy";
    trackinsight-proxy.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{ self, nixpkgs, home-manager, navidrome-dl, ... }:
    let
      system = "x86_64-linux";


      nixpkgsConfig = {
        allowUnfree = true;
        android_sdk.accept_license = true;
      };

      pkgsFor = lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        s: import nixpkgs {
          system = s;
          config = nixpkgsConfig;
          overlays = import ./overlays/all.nix { inherit lib inputs; };
        }
      );

      pkgs = pkgsFor.${system};

      hostsInfo = import ./hosts.nix { inherit lib; };

      commonModules = [
        inputs.sops-nix.nixosModules.sops
        ./modules/system
        ./system/shared
      ];

      serverModules = [
        inputs.quits.nixosModules.quits-server
        inputs.quits.nixosModules.quits-web
        inputs.justshop.nixosModules.default
        inputs.open-road-incidents.nixosModules.default
        inputs.open-fuel-prices.nixosModules.default
        inputs.nixos-mail.nixosModules.default
        inputs.idrac-kvm.nixosModules.web
        ./system/server
      ];

      clientModules = [
        inputs.lanzaboote.nixosModules.lanzaboote
        inputs.neotinea.nixosModules.default
        home-manager.nixosModules.home-manager
        {
          home-manager.backupFileExtension = "hm-backup";
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = { inherit inputs lib hostsInfo; };
          home-manager.sharedModules = [
            inputs.sops-nix.homeManagerModules.sops
            inputs.nix-index-db.homeModules.nix-index
            inputs.neotinea.homeModules.default
            inputs.nc-sync.homeModules.default
            ./modules/home
          ];
        }
        ./system/client
      ];

      lib = nixpkgs.lib.extend (
        self: super:
        { mine = import ./lib { lib = self; inherit hostsInfo; }; }
        // home-manager.lib
      );

      hostBuilders = import ./lib/hosts.nix {
        inherit lib inputs hostsInfo commonModules serverModules clientModules pkgsFor;
      };

      buildableHosts = lib.filterAttrs (name: value: value.class != "foreign") hostsInfo.hosts;

      serverSpecs = lib.mapAttrs (name: value: hostBuilders.serverSpec value)
        (lib.filterAttrs (name: value: value.class == "server") hostsInfo.hosts);

      colmenaHive = pkgs.colmena.makeHive ({
        meta = {
          description = "Fleet";
          nixpkgs = pkgs;
          nodeNixpkgs = lib.mapAttrs (name: value: value.pkgs) serverSpecs;
          nodeSpecialArgs = lib.mapAttrs (name: value: value.specialArgs) serverSpecs;
        };
      } // lib.mapAttrs (name: value: { imports = value.modules; }) serverSpecs);

      nixosConfigurations = lib.mapAttrs (name: value:
        if value.class == "server" then colmenaHive.nodes.${name} else hostBuilders.mkPersonal value
      ) buildableHosts;
    in
    {
      inherit nixosConfigurations colmenaHive;

      hosts = hostsInfo;

      packages.${system} =
        {
          infra = pkgs.callPackage ./tools/infra.nix { };
          wg-keys = pkgs.callPackage ./tools/wg-keys.nix { };
          sops-keys = pkgs.callPackage ./tools/sops-keys.nix { };
          infra-config = pkgs.callPackage ./tools/infra-config.nix {
            inherit (inputs) terranix;
            inherit hostsInfo;
            servers = lib.getAttrs (lib.attrNames serverSpecs) nixosConfigurations;
          };
        }
        // lib.filterAttrs (_: lib.isDerivation)
          (lib.getAttrs (lib.attrNames (import ./pkgs { inherit lib inputs; } pkgs pkgs)) pkgs);

      checks.${system}.restock-watch = pkgs.runCommand "restock-watch-test" { } ''
        ${pkgs.python3}/bin/python3 ${./services/restock}/test_restock_watch.py && touch $out
      '';

      devShells.${system}.default = pkgs.mkShell {
        buildInputs = [ pkgs.sops pkgs.age pkgs.colmena pkgs.openssl ];
      };
    };
}
