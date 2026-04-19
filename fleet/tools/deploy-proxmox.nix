{ pkgs
, fleetInfo
, ...
}:

let

  vzdump = "/var/lib/vz/dump";

in pkgs.writeShellScriptBin "deploy-promox" ''
  if [ "$#" -ne 4 ]; then
    echo "Usage: $0 <node-name> <vm-id> <rack-id> <storage>"
    exit -1
  fi

  echo Building proxmox image for vm $1 to deploy on $3...
  nix build .#nixosConfigurations.$1.config.system.build.image

  result=$(readlink -f ./result)
  vma=vzdump-qemu-$1.vma.zst
  target=root@$3.pve.${fleetInfo.internalDomain}

  echo Transferring image for vm $1 to $3...
  scp $result/$vma $target:${vzdump}

  echo Restoring vm from backup to storage $4
  ssh $target qmrestore ${vzdump}/$vma $2 --unique true --storage $4

  echo Starting vm
  ssh $target qm start $2

  echo Removing backup file
  ssh $target rm ${vzdump}/$vma
''
