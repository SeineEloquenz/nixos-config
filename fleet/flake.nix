{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    colmena.url = "github:zhaofengli/colmena";
    colmena.inputs.nixpkgs.follows = "nixpkgs";

    nixos-generators.url = "github:nix-community/nixos-generators";
    nixos-generators.inputs.nixpkgs.follows = "nixpkgs";

    emberkeyd.url = "git+https://github.com/embertalk-org/emberkeyd?submodules=1";
    emberkeyd.inputs.nixpkgs.follows = "nixpkgs";

    dell-fan-control.url = "github:SeineEloquenz/dell-r710-fan-control-nix";
    dell-fan-control.inputs.nixpkgs.follows = "nixpkgs";

    dyndns-nc.url = "github:SeineEloquenz/dyndns-nc-nix";
    dyndns-nc.inputs.nixpkgs.follows = "nixpkgs";

    matrix-spotdl.url = "gitlab:a-0/matrix-spotdl";
    matrix-spotdl.inputs.nixpkgs.follows = "nixpkgs";

    nixarr.url = "github:rasmus-kirk/nixarr";
    nixarr.inputs.nixpkgs.follows = "nixpkgs";

    nixos-mail.url = "gitlab:simple-nixos-mailserver/nixos-mailserver/master";
    nixos-mail.inputs.nixpkgs.follows = "nixpkgs";

    homepage.url = "git+https://github.com/SeineEloquenz/homepage?submodules=1";
    homepage.inputs.nixpkgs.follows = "nixpkgs";

    justshop.url = "github:SeineEloquenz/justshop";
    justshop.inputs.nixpkgs.follows = "nixpkgs";

    # Remove after https://github.com/NixOS/nixpkgs/pull/270215 has been merged
    mtv-dl.url = "github:jtrees/nixpkgs/init-mtv-dl";
  };

  description = "Fleet Configuration";

  outputs = inputs@{
    self,
    nixpkgs,
    colmena,
    nixos-generators,
    emberkeyd,
    dell-fan-control,
    dyndns-nc,
    matrix-spotdl,
    nixarr,
    nixos-mail,
    homepage,
    justshop,
    mtv-dl,
  }:
  let

    mkPkgs = pkgs: system: import pkgs {
      inherit system;
      config = { allowUnfree = true; };  
      overlays = [
        (final: prev:  {
          mtv-dl = mtv-dl.legacyPackages.${system}.mtv-dl;
          calibre-web = final.callPackage "${
            prev.fetchFromGitHub {
              owner = "stepbrobd";
              repo = "nixpkgs";
              rev = "calibre-web";
              sha256 = "sha256-O+O/6/sOVYK1pDR+A1ctNZDH8vDXzGoDOJDp9u/wwwM=";
            }
          }/pkgs/by-name/ca/calibre-web/package.nix" { };

          calibre = prev.calibre.overrideAttrs {
            installPhase = ''
            runHook preInstall

            export QMAKE="${prev.qt6.qtbase}/bin/qmake"

            python setup.py install --root=$out \
            --prefix=$out \
            --libdir=$out/lib \
            --staging-root=$out \
            --staging-libdir=$out/lib \
            --staging-sharedir=$out/share

            PYFILES="$out/bin/* $out/lib/calibre/calibre/web/feeds/*.py
            $out/lib/calibre/calibre/ebooks/metadata/*.py
            $out/lib/calibre/calibre/ebooks/rtf2xml/*.py"

            sed -i "s/env python[0-9.]*/python/" $PYFILES
            sed -i "2i import sys; sys.argv[0] = 'calibre'" $out/bin/calibre

            mkdir -p $out/share
            cp -a man-pages $out/share/man

            runHook postInstall
            '';
          };
        })
      ];
    };
    mkStable = mkPkgs nixpkgs;

    mkLib = import ./lib;
    lib = nixpkgs.lib.extend(self: super: {
      fleet = mkLib {
        lib = self;
        inherit fleetInfo inputs foreignModules mkStable;
      };
    });

    fleetInfo = import ./fleet.nix { inherit lib; };

    foreignModules = [
      dell-fan-control.nixosModules.default
      dyndns-nc.nixosModules.default
      emberkeyd.nixosModules.default
      justshop.nixosModules.default
      matrix-spotdl.nixosModules.default
      nixarr.nixosModules.default
      nixos-mail.nixosModules.default
    ];

    conf = self.nixosConfigurations;

  in
  {

    nixosConfigurations = with lib; let targetHosts = (lib.mapAttrsToList (name: value: value.targetHost) fleetInfo.hosts);
    in assert length targetHosts == length (unique targetHosts); lib.mapAttrs (name: value: lib.fleet.mkHost value) (lib.filterAttrs (name: value: value.sv != "foreign") fleetInfo.hosts);

    colmena = {
      meta = {
        description = "Fleet Configuration";
        nixpkgs = mkStable "x86_64-linux";
        nodeNixpkgs = builtins.mapAttrs (name: value: value.pkgs) conf;
        nodeSpecialArgs = builtins.mapAttrs (name: value: value._module.specialArgs) conf;
      };
    } // builtins.mapAttrs (name: value: { imports = value._module.args.modules; }) conf;

    fleet = fleetInfo;

    packages."x86_64-linux" = let pkgs = mkStable "x86_64-linux"; in {
      colmena = pkgs.colmena;
      deploy-proxmox = pkgs.callPackage ./tools/deploy-proxmox.nix { inherit fleetInfo; };
    };

    devShells."x86_64-linux".default = let pkgs = mkStable "x86_64-linux"; in pkgs.mkShell {
      buildInputs = with pkgs; [ keepassxc ];
    };
  };
}
