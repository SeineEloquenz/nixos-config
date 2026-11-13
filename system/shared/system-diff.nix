{ lib, pkgs, ... }:
{
  system.activationScripts.system-diff = {
    supportsDryActivation = true; # safe: only outputs to stdout
    text = ''
      if [ -e /run/current-system ]; then
        ${lib.getExe pkgs.dix} diff /run/current-system $systemConfig
      fi
    '';
  };
}
