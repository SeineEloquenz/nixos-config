{ pkgs
, fleetInfo
, ...
}:

let

  vzdump = "/var/lib/vz/dump";
  storage = "local-zfs";

in pkgs.writeShellScriptBin "deploy-promox" ''
  if [ "$#" -ne 3 ]; then
    echo You need to pass the configuration name, the resulting vm id and target rack to deploy on
    exit -1
  fi

  echo Building proxmox image for vm $1 to deploy on $3...
  nix build .#nixosConfigurations.$1.config.formats.proxmox

  result=$(readlink -f ./result)
  vma=$(basename $result)
  target=root@$3.pve.${fleetInfo.internalDomain}

  echo Transferring image for vm $1 to $3...
  scp $result $target:${vzdump}

  echo Restoring vm from backup
  ssh $target qmrestore ${vzdump}/$vma $2 --unique true --storage ${storage}

  echo Starting vm
  ssh $target qm start $2

  echo Removing backup file
  ssh $target rm ${vzdump}/$vma
''
