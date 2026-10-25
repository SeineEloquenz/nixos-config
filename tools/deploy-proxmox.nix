{ pkgs
, lib
, hostsInfo
, ...
}:

let

  vzdump = "/var/lib/vz/dump";

  ipCase = lib.concatStringsSep "\n" (lib.mapAttrsToList
    (name: h: "    ${name}) node_ip='${h.targetHost}' ;;")
    (lib.filterAttrs (n: h: (h.class or "foreign") == "server") hostsInfo.hosts));

in pkgs.writeShellScriptBin "deploy-proxmox" ''
  if [ "$#" -ne 5 ]; then
    echo "Usage: $0 <node-name> <vm-id> <rack-id> <storage> <host-key-file>"
    echo "  <host-key-file> is the pre-generated ed25519 private host key. Run"
    echo "  tools/add-host.sh first so its age recipient is in .sops.yaml and the"
    echo "  shared secret is re-encrypted, so the node can decrypt on first boot."
    exit 1
  fi

  node="$1"
  keyfile="$5"

  case "$node" in
${ipCase}
    *) echo "unknown node: $node" >&2; exit 1 ;;
  esac

  if [ ! -f "$keyfile" ] || [ ! -f "$keyfile.pub" ]; then
    echo "host key pair not found: $keyfile[.pub]" >&2
    exit 1
  fi

  echo Building proxmox image for vm $node to deploy on $3...
  nix build .#nixosConfigurations.$node.config.system.build.image

  result=$(readlink -f ./result)
  vma=vzdump-qemu-$node.vma.zst
  target=root@$3.pve.${hostsInfo.internalDomain}

  echo Transferring image for vm $node to $3...
  scp $result/$vma $target:${vzdump}

  echo Restoring vm from backup to storage $4
  ssh $target qmrestore ${vzdump}/$vma $2 --unique true --storage $4

  # proxmox-image.nix always exports the disk as virtio0, but profiles/vm installs grub on /dev/sda
  echo Remapping disk from virtio0 to scsi0
  vol=$(ssh $target qm config $2 | sed -n 's/^virtio0: \([^,]*\).*/\1/p')
  ssh $target "qm set $2 --delete virtio0 && qm set $2 --scsi0 $vol,iothread=1,discard=on,ssd=1 --boot order=scsi0"

  echo Starting vm
  ssh $target qm start $2

  echo Removing backup file
  ssh $target rm ${vzdump}/$vma

  sshopts="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5"

  echo "Waiting for $node ($node_ip) to boot..."
  until ssh $sshopts alexa@$node_ip true 2>/dev/null; do sleep 3; done

  echo "Seeding host key and rebooting $node..."
  scp $sshopts "$keyfile" alexa@$node_ip:/tmp/hostkey
  scp $sshopts "$keyfile.pub" alexa@$node_ip:/tmp/hostkey.pub
  ssh $sshopts alexa@$node_ip "\
    sudo install -m600 /tmp/hostkey /etc/ssh/ssh_host_ed25519_key && \
    sudo install -m644 /tmp/hostkey.pub /etc/ssh/ssh_host_ed25519_key.pub && \
    sudo rm -f /tmp/hostkey /tmp/hostkey.pub && \
    sudo reboot" || true

  echo "$node is rebooting with its real host key; sops decrypts on boot."
''
