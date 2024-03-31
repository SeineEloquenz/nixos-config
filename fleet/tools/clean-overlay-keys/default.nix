{ writeShellScriptBin
, lib
, ... }:
let

  hosts = lib.fleet.nixHosts;

in writeShellScriptBin "gen-overlay-keys" ''
  echo Cleaning keys...
  shopt -s extglob
  rm -f ../.fleet-secrets/secrets/overlay/!(${lib.concatStringsSep "|" (map (host: host.name) hosts)}).p*
  rm -f ./services/overlay/pubkeys/!(${lib.concatStringsSep "|" (map (host: host.name) hosts)}).p*
  echo Finished cleaning keys
''
