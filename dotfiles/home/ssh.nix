{ config, pkgs, ... }:{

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
      "nix-cache" = {
        identityFile = "~/.ssh/keys/id_ecdsa";
        user = "alexa";
        hostname = "nix-cache.internal.mondcarion.group";
      };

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

      "gaymops.mondcarion.group" = {
        identityFile = "~/.ssh/keys/id_ecdsa";
      };

      "mail.mondcarion.group" = {
        identityFile = "~/.ssh/keys/id_ecdsa";
      };

      "genie.internal.mondcarion.group" = {
        user = "pi";
        identityFile = "~/.ssh/keys/id_ecdsa";
      };

      "rack-0.pve.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/rack-0";
      };

      "gate.internal.mondcarion.group" = {
        identityFile = "~/.ssh/keys/guests";
      };

      "docker.internal.mondcarion.group" = {
        identityFile = "~/.ssh/keys/guests";
      };

      "dns.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "postgres.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "cloud.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "fancontrol-0.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "navidrome.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "mumble.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "matrix.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "tts.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "nix-cache.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/keys/guests";
      };

      "pc.internal.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/keys/id_ecdsa";
      };

      "pc.offsite.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/keys/id_ecdsa";
      };

      "zenbook.internal.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/keys/id_ecdsa";
      };

      "zenbook.offsite.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/keys/id_ecdsa";
      };

      "genesis.offsite.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/keys/id_ecdsa";
      };
    };
  };
}
