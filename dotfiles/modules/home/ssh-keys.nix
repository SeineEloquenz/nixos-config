{ config, lib, pkgs, ... }:

with lib;

let

  createKey = name: {
    name = "ssh-" + name;
    value = {
      path = "/home/${config.home.username}/.ssh/keys/${name}";
      sopsFile = ./../../secrets/ssh/${name};
      format = "binary";
    };
  };

  privateKeys = listToAttrs (map (name: createKey name) config.ssh.keys);
  publicKeys = listToAttrs (map (name: createKey "${name}.pub") config.ssh.keys);

in {

  options.ssh = {
    keys = mkOption {
      type = types.listOf types.str;
      default = {};
    };
  };

  config = {
    sops.secrets = recursiveUpdate privateKeys publicKeys;
  };
}
