{ config, pkgs, lib, ... }:
let

  internalDomain = "i.eloque.nz";

  beforeInternalWildcard = lib.hm.dag.entryBefore [ "*.${internalDomain}" ];

  mainId = {
    user = "alexa";
    identityFile = "~/.ssh/id_ecdsa";
  };

  guest = {
    user = "alexa";
    identityFile = "~/.ssh/guests";
  };
in {

  ssh.keys = [
    "id_ecdsa"
    "id_rsa"
    "aur"
    "scc"
    "ps_tm"
    "guests"
    "rack-0"
  ];

  programs.ssh = {

    enable = true;
    
    extraConfig = ''
      IdentityFile /home/${config.home.username}/.ssh/id_ecdsa
      AddKeysToAgent yes
    '';

    matchBlocks = {

      "aur.archlinux.org" = {
        user = "aur";
        identityFile = "~/.ssh/aur";
      };

      "git.scc.kit.edu" = {
        identityFile = "~/.ssh/scc";
      };

      "github.com" = {
        user = "git";
        identityFile = "~/.ssh/id_rsa";
      };

      "mail.mondcarion.group" = guest;

      "rack-0.pve.${internalDomain}" = beforeInternalWildcard {
        user = "root";
        identityFile = "~/.ssh/rack-0";
      };

      "fancontrol-0.${internalDomain}" = beforeInternalWildcard {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "10.0.0.*" = guest;

      "*.${internalDomain}" = guest;

    };
  };
}

