{ config, pkgs, ... }:
let

  internalDomain = "i.eloque.nz";

  mainId = {
    user = "alexa";
    identityFile = "~/.ssh/keys/id_ecdsa";
  };

  guest = {
    user = "alexa";
    identityFile = "~/.ssh/keys/guests";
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
      IdentityFile /home/${config.home.username}/.ssh/keys/id_ecdsa
      AddKeysToAgent yes
    '';

    matchBlocks = {

      "aur.archlinux.org" = {
        user = "aur";
        identityFile = "~/.ssh/keys/aur";
      };

      "git.scc.kit.edu" = {
        identityFile = "~/.ssh/keys/scc";
      };

      "github.com" = {
        user = "git";
        identityFile = "~/.ssh/keys/id_rsa";
      };

      "mail.mondcarion.group" = mainId;

      "rack-0.pve.${internalDomain}" = {
        user = "root";
        identityFile = "~/.ssh/keys/rack-0";
      };

      "fancontrol-0.${internalDomain}" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "matrix-old.${internalDomain}" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "10.0.0.*" = guest;
    };
  };
}

