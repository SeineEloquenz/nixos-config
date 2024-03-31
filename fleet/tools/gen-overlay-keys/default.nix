{ writeShellScriptBin
, lib
, wireguard-tools
, ... }:
let

  hosts = lib.fleet.nixHosts;

in writeShellScriptBin "gen-overlay-keys" ''
  umask 077
  pushd ../.fleet-secrets/secrets/overlay > /dev/null
  machines="${lib.concatStringsSep " " (map (host: host.name) hosts)}"
  for machine in $machines;
  do
    echo Generating key for $machine
    ${wireguard-tools}/bin/wg genkey > $machine.priv
    ${wireguard-tools}/bin/wg pubkey < $machine.priv > ~/.fleet/services/overlay/pubkeys/$machine.pub
  done
  popd > /dev/null
  echo Finished generating new keys
''
