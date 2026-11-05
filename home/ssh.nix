{ config, pkgs, lib, hostsInfo, ... }:
let

  inherit (hostsInfo) internalDomain hypervisor;

  beforeInternalWildcard = lib.hm.dag.entryBefore [ "*.${internalDomain}" ];

  mainId = {
    user = "alexa";
    identityFile = "~/.ssh/id_ed25519";
  };

  guest = {
    user = "alexa";
    identityFile = "~/.ssh/guests";
  };
in {

  ssh.keys = [
    "id_ed25519"
    "guests"
    "rack-0"
  ];

  # SSH in FHSEnv workaround
  home.file.".ssh/config" = {
    target = ".ssh/config_source";
    onChange = ''
      chmod 600 ~/.ssh/config
      cat ~/.ssh/config_source > ~/.ssh/config
      chmod 400 ~/.ssh/config
    '';
  };

  programs.ssh = {

    enable = true;
    enableDefaultConfig = false;
    
    settings = {

      "mail.eloque.nz" = guest;

      "luks.${hypervisor.fqdn}" = beforeInternalWildcard {
        user = "root";
        identityFile = "~/.ssh/rack-0";
      };

      ${hypervisor.fqdn} = beforeInternalWildcard {
        user = "root";
        identityFile = "~/.ssh/rack-0";
      };

      "fancontrol-0.${internalDomain}" = beforeInternalWildcard {
        user = "root";
        identityFile = "~/.ssh/guests";
      };

      "pbs.${internalDomain}" = beforeInternalWildcard {
        user = "root";
        identityFile = "~/.ssh/id_ed25519";
      };

      "${hostsInfo.guestNet.prefix}.*" = guest;

      "*.${internalDomain}" = guest;

      "*" = {
        identityFile = "${config.home.homeDirectory}/.ssh/id_ed25519";
        addKeysToAgent = "yes";
      };
    };
  };
}

