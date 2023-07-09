{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-23.05";
    colmena = {
      url = "github:zhaofengli/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  description = "Fleet Configuration";

  outputs = inputs@{ self, nixpkgs, colmena }:
  let

    mkPkgs = system: import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };  
    };

    lib = nixpkgs.lib;

    mkHost =
    { name
    , service
    , targetUser ? "alexa"
    , targetHost
    , tags
    , tz ? "Europe/Berlin"
    , system ? "x86_64-linux"
    , hwProfile ? ./profiles/vm
    , sv
    }: nixpkgs.lib.nixosSystem {
      inherit system lib;
      pkgs = mkPkgs system;
      modules = [
        ./modules
        ./defaults
        hwProfile
        service
        {
          deployment = {
            targetUser = targetUser;
            targetHost = targetHost;
            tags = tags;
            buildOnTarget = true;
          };
        }
        {
          networking.hostName = name;
          time.timeZone = tz;
          system.stateVersion = sv;
        }
      ];
      extraModules = [
        colmena.nixosModules.deploymentOptions
      ];
      specialArgs = { inherit inputs lib; };
    };

    conf = self.nixosConfigurations;

  in
  {

    nixosConfigurations = {
      dns = mkHost {
        name = "dns";
        service = ./services/dns;
        targetHost = "192.168.178.24";
        tags = [ "infra" ];
        system = "aarch64-linux";
        hwProfile = ./profiles/raspi3b;
        sv = "23.05";
      };      

      cloud = mkHost {
        name = "cloud";
        service = ./services/nextcloud;
        targetHost = "192.168.178.253";
        tags = [ "public" ];
        sv = "23.05";
      };

      vault = mkHost {
        name = "vault";
        service = ./services/vaultwarden;
        targetHost = "192.168.178.252";
        tags = [ "public" ];
        sv = "23.05";
      };
    };

    colmena = {
      meta = {
        description = "Fleet Configuration";
        nixpkgs = mkPkgs "x86_64-linux";
        nodeNixpkgs = builtins.mapAttrs (name: value: value.pkgs) conf;
        nodeSpecialArgs = builtins.mapAttrs (name: value: value._module.specialArgs) conf;
      };
    } // builtins.mapAttrs (name: value: { imports = value._module.args.modules; }) conf;

    packages."x86_64-linux".default = (mkPkgs "x86_64-linux").colmena;
  };
}
