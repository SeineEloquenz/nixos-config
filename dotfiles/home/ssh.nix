{ config, pkgs, ... }:
let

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

      "rack-0.pve.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/rack-0";
      };

      "freeepic.internal.mondcarion.group" = guest;
      "gate.internal.mondcarion.group" = guest;
      "docker.internal.mondcarion.group" = guest;
      "dns.internal.mondcarion.group" = guest;
      "cloud.internal.mondcarion.group" = guest;

      "fancontrol-0.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "navidrome.internal.mondcarion.group" = {
        identityFile = "~/.ssh/keys/guests";
      };

      "matrix.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "vault.internal.mondcarion.group" = guest;

      "nix-cache.internal.mondcarion.group" = {
        identityFile = "~/.ssh/keys/guests";
      };

      "pc.internal.mondcarion.group" = mainId;
      "pc.offsite.mondcarion.group" = mainId;
      "zenbook.internal.mondcarion.group" = mainId;
      "zenbook.offsite.mondcarion.group" = mainId;
      "genesis.offsite.mondcarion.group" = mainId;
    };
  };
}

