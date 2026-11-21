{ config, lib, pkgs, ... }:

let

  createKey = name: {
    name = "ssh-" + name;
    value = {
      path = "${config.home.homeDirectory}/.ssh/${name}";
      sopsFile = ./../../secrets/ssh/${name};
      format = "binary";
    };
  };

  privateKeys = lib.listToAttrs (map createKey config.ssh.keys);
  publicKeys = lib.listToAttrs (map (name: createKey "${name}.pub") config.ssh.keys);

in {

  options.ssh = {
    keys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
    };
  };

  config = {
    sops.secrets = lib.recursiveUpdate privateKeys publicKeys;
  };
}
