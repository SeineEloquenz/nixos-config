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

    colmena.url = "github:nix-community/colmena";
    colmena.inputs.nixpkgs.follows = "nixpkgs";
    colmena.inputs.stable.follows = "nixpkgs";

    quits.url = "github:SeineEloquenz/quits";
    quits.inputs.nixpkgs.follows = "nixpkgs";
    quits.inputs.rust-overlay.follows = "lanzaboote/rust-overlay";

    quits-web.url = "github:SeineEloquenz/quits/web";
    quits-web.flake = false;

    nixos-mail.url = "gitlab:simple-nixos-mailserver/nixos-mailserver";
    nixos-mail.inputs.nixpkgs.follows = "nixpkgs";

    homepage.url = "git+https://github.com/SeineEloquenz/homepage";
    homepage.inputs.nixpkgs.follows = "nixpkgs";

    justshop.url = "github:SeineEloquenz/justshop";
    justshop.inputs.nixpkgs.follows = "nixpkgs";

    navidrome-dl.url = "github:SeineEloquenz/navidrome/dl";
    navidrome-dl.inputs.nixpkgs.follows = "nixpkgs";

    terranix.url = "github:terranix/terranix";
    terranix.inputs.nixpkgs.follows = "nixpkgs";

    idrac-kvm.url = "github:SeineEloquenz/idrac-6-rs";
    idrac-kvm.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{ self, nixpkgs, home-manager, colmena, navidrome-dl, ... }:
    let
      system = "x86_64-linux";

      pkgsOverlay = import ./pkgs { inherit lib inputs; };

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
        inputs.nixos-mail.nixosModules.default
        inputs.idrac-kvm.nixosModules.web
        ./system/server
      ];

      clientModules = [
        inputs.lanzaboote.nixosModules.lanzaboote
        home-manager.nixosModules.home-manager
        {
          home-manager.backupFileExtension = "hm-backup";
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = { inherit inputs lib; };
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
        let
          mine = import ./lib {
            lib = self;
            inherit inputs hostsInfo commonModules serverModules clientModules pkgsFor;
          };
        in
        { inherit mine; }
        // home-manager.lib
      );

      buildableHosts = lib.filterAttrs (name: value: (value.class or "foreign") != "foreign") hostsInfo.hosts;

      nixosConfigurations = lib.mapAttrs (name: value: lib.mine.mkHost value) buildableHosts;

      serverSpecs = lib.mapAttrs (name: value: lib.mine.serverSpec value)
        (lib.filterAttrs (name: value: value.class == "server") hostsInfo.hosts);

      acmeDomains = lib.filterAttrs (_: domains: domains != [ ]) (lib.mapAttrs
        (_: host: lib.concatMap (cert: [ cert.domain ] ++ cert.extraDomainNames)
          (lib.attrValues host.config.security.acme.certs))
        (lib.filterAttrs (name: _: serverSpecs ? ${name}) nixosConfigurations));

      dyndnsRecords = lib.mapAttrs
        (_: host: map (s: {
          inherit (s) domain;
          subname = if (s.host or "@") == "@" then "" else s.host;
          type = { ipv4 = "A"; ipv6 = "AAAA"; }.${s.ip_version};
        }) (builtins.fromJSON host.config.sops.templates."ddns-updater.json".content).settings)
        (lib.filterAttrs (name: host: serverSpecs ? ${name} && host.config.services.ddns-updater.enable) nixosConfigurations);
    in
    {
      inherit nixosConfigurations;

      colmenaHive = colmena.lib.makeHive ({
        meta = {
          description = "Fleet";
          nixpkgs = pkgs;
          nodeNixpkgs = lib.mapAttrs (name: value: pkgsFor.${value.system})
            (lib.filterAttrs (name: value: value.system != system) serverSpecs);
          nodeSpecialArgs = lib.mapAttrs (name: value: value.specialArgs) serverSpecs;
        };
      } // lib.mapAttrs (name: value: { imports = value.modules; }) serverSpecs);

      hosts = hostsInfo;

      packages.${system} =
        {
          inherit (pkgs) colmena;
          infra = pkgs.callPackage ./tools/infra.nix { inherit (inputs) terranix; inherit hostsInfo acmeDomains dyndnsRecords; };
        }
        // lib.filterAttrs (_: lib.isDerivation) (pkgsOverlay pkgs pkgs);

      checks.${system}.restock-watch = pkgs.runCommand "restock-watch-test" { } ''
        ${pkgs.python3}/bin/python3 ${./services/restock}/test_restock_watch.py && touch $out
      '';

      devShells.${system}.default = pkgs.mkShell {
        buildInputs = [ pkgs.sops pkgs.age pkgs.ssh-to-age pkgs.colmena pkgs.openssl ];
      };
    };
}
