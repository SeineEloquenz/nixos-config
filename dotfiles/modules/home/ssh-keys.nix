{ config, lib, pkgs, ... }:

with lib;

let
  sshKey = types.submodule ({config, ... }: {
    options = {
      dir = mkOption {
        type = types.str;
        default = "";
        description = ''
          Directory under which the key should be put
        '';
      };
      pub = mkOption {
        type = types.str;
        description = ''
          Associated public key
        '';
      };
    };
  });

  dirPath = dir: if stringLength dir > 0 then dir + "/" else dir;

  createPrivateKey = name: key: {
    name = "ssh-" + name;
    value = {
      path = "/home/${config.home.username}/.ssh/${dirPath key.dir}${name}";
      sopsFile = ./../../secrets/ssh/${name};
      format = "binary";
    };
  };

  createPublicKey = name: key: {
    name = ".ssh/${dirPath key.dir}${name}.pub";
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
