{ config, lib, pkgs, ... }:

let
  cfg = config.networking.networkmanager;

  createSecret = secretName: ssid: {
    name = sanitizeName secretName;
    value = {
      owner = "root";
      format = "binary";
      path = "/etc/NetworkManager/system-connections/${ssid}.nmconnection";
      sopsFile = ./../../secrets/networks/${sanitizeName secretName}.nmconnection;
    };
  };

  sanitizeName = name: lib.replaceStrings [" "] ["-"] name;

  createGeneric = ssid: createSecret ssid ssid;

  createSpecific = name: createSecret ("${config.networking.hostName}/" + name) name;


  sopsGenerics = lib.listToAttrs (map createGeneric config.networking.networkmanager.generic-networks);
  sopsSpecifics = lib.listToAttrs (map createSpecific config.networking.networkmanager.specific-networks);
in {

  options.networking.networkmanager = {
    generic-networks = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
    };
    specific-networks = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets = lib.recursiveUpdate sopsGenerics sopsSpecifics;
  };
}
