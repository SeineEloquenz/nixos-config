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
        identityFile = "~/.ssh/id_ecdsa";
        user = "alexa";
        hostname = "nix-cache.internal.mondcarion.group";
      };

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

      "gaymops.mondcarion.group" = {
        identityFile = "~/.ssh/id_ecdsa";
      };

      "mail.mondcarion.group" = {
        identityFile = "~/.ssh/id_ecdsa";
      };

      "genie.internal.mondcarion.group" = {
        user = "pi";
        identityFile = "~/.ssh/id_ecdsa";
      };

      "rack-0.pve.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/rack-0";
      };

      "gate.internal.mondcarion.group" = {
        identityFile = "~/.ssh/guests";
      };

      "docker.internal.mondcarion.group" = {
        identityFile = "~/.ssh/guests";
      };

      "dns.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "postgres.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "cloud.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "fancontrol-0.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "navidrome.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "mumble.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "matrix.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "tts.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "nix-cache.internal.mondcarion.group" = {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "pc.internal.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/id_ecdsa";
      };

      "pc.offsite.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/id_ecdsa";
      };

      "zenbook.internal.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/id_ecdsa";
      };

      "zenbook.offsite.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/id_ecdsa";
      };

      "genesis.offsite.mondcarion.group" = {
        user = "alexa";
        identityFile = "~/.ssh/id_ecdsa";
      };
    };
  };
}
