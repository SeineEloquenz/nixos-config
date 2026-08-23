{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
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

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";
  };

  description = "Fleet Configuration";

  outputs = inputs@{
    self,
    nixpkgs,
    colmena,
    quits,
    quits-web,
    dyndns-nc,
    nixos-mail,
    homepage,
    justshop,
    navidrome-dl,
    idrac-kvm,
    sops-nix,
    ...
  }:
  let

    pkgs = import nixpkgs {
      system = "x86_64-linux";
      config = { allowUnfree = true; };  
      overlays = [
        (import ./pkgs)
        navidrome-dl.overlays.default
      ];
    };

    mkLib = import ./lib;
    lib = nixpkgs.lib.extend(self: super: {
      fleet = mkLib {
        lib = self;
        inherit pkgs fleetInfo inputs foreignModules;
      };
    });

    fleetInfo = import ./fleet.nix { inherit lib; };

    foreignModules = [
      quits.nixosModules.quits-server
      quits.nixosModules.quits-web
      dyndns-nc.nixosModules.default
      justshop.nixosModules.default
      nixos-mail.nixosModules.default
      idrac-kvm.nixosModules.web
      sops-nix.nixosModules.sops
    ];

  in
  {

    nixosConfigurations = with lib; let targetHosts = (lib.mapAttrsToList (name: value: value.targetHost) fleetInfo.hosts);
    in assert length targetHosts == length (unique targetHosts); lib.mapAttrs (name: value: lib.fleet.mkHost value) (lib.filterAttrs (name: value: value.sv != "foreign") fleetInfo.hosts);

    colmenaHive = colmena.lib.makeHive ({
      meta = {
        description = "Fleet Configuration";
        nodeNixpkgs = builtins.mapAttrs (name: value: value.pkgs) self.nixosConfigurations;
        nodeSpecialArgs = builtins.mapAttrs (name: value: value._module.specialArgs) self.nixosConfigurations;
        nixpkgs = pkgs;
      };
    } // builtins.mapAttrs (name: value: { imports = value._module.args.modules; }) self.nixosConfigurations);

    fleet = fleetInfo;

    packages."x86_64-linux" = {
      colmena = colmena.packages."x86_64-linux".colmena;
      deploy-proxmox = pkgs.callPackage ./tools/deploy-proxmox.nix { inherit fleetInfo; };
    };

    devShells."x86_64-linux".default = pkgs.mkShell {
      buildInputs = with pkgs; [ sops age ssh-to-age ];
    };
  };
}
