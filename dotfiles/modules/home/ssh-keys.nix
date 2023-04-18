{ config, lib, pkgs, ... }:

with lib;

let
  sshKey = types.submodule ({config, ... }: {
    options = {
      pub = mkOption {
        type = types.str;
        description = ''
          Associated public key
        '';
      };
    };
  });

  createPrivateKey = name: key: {
    name = "ssh-" + name;
    value = {
      path = "/home/${config.home.username}/.ssh/${name}";
      sopsFile = ./../../secrets/ssh/${name};
      format = "binary";
    };
  };

  createPublicKey = name: key: {
    name = ".ssh/${name}.pub";
    value = {
      text = key.pub;
    };
  };

  privateKeys = mapAttrs' createPrivateKey config.ssh.keys;
  publicKeys = mapAttrs' createPublicKey config.ssh.keys;

in {

  options.ssh = {
    keys = mkOption {
      type = types.attrsOf sshKey;
      default = {};
    };
  };

  config = {
    sops.secrets = privateKeys;
    home.file = publicKeys;
  };
}
