{ lib, hostsInfo, servers, ... }:
let
  hypervisor = hostsInfo.hypervisor;

  tf = expr: "\${${expr}}";

  guests = lib.filterAttrs (_: h: h ? guestId) hostsInfo.hosts;

  vms = lib.filterAttrs (_: h: h ? vm) guests;

  containers = lib.filterAttrs (_: h: h ? lxc) guests;

  isStateful = h: lib.elem "stateful" (h.tags or [ ]);

  image = name: fallback: tf ''try(proxmox_virtual_environment_file.image["${name}"].id, ${fallback})'';

  isQcow2 = ''endswith(each.value, ".qcow2")'';

  existingGuestIds = "concat(data.proxmox_virtual_environment_vms.existing.vms[*].vm_id, data.proxmox_virtual_environment_containers.existing.containers[*].vm_id)";

  exists = name: h: {
    condition = tf ''contains(keys(var.images), "${name}") || contains(${existingGuestIds}, ${toString h.guestId})'';
    error_message = "${name} does not exist yet, create it with infra create";
  };

  certNames = host: lib.concatMap (cert: [ cert.domain ] ++ cert.extraDomainNames)
    (lib.attrValues host.config.security.acme.certs);

  backupJob = {
    vmid = map toString (lib.sort lib.lessThan
      (lib.mapAttrsToList (_: h: h.guestId) (lib.filterAttrs (_: isStateful) guests)));
    enabled = true;
    compress = "zstd";
    mode = "snapshot";
    mailnotification = "always";
    notification_mode = "notification-system";
  };
in
{
  imports = [ ./dns.nix ./tokens.nix ./acme.nix ./node.nix ./firewall.nix ];

  _module.args = {
    inherit hypervisor guests tf;
    tfName = builtins.replaceStrings [ "-" "." ] [ "_" "_" ];

    acmeDomains = lib.filterAttrs (_: names: names != [ ]) (lib.mapAttrs (_: certNames) servers);

    dyndnsRecords = lib.mapAttrs (_: host: host.config.services.dyndns.records)
      (lib.filterAttrs (_: host: host.config.services.ddns-updater.enable) servers);
  };

  terraform = {
    required_providers = {
      proxmox.source = "bpg/proxmox";
      desec.source = "timofurrer/desec";
    };

    encryption = {
      key_provider.pbkdf2.state.passphrase = tf "var.state_passphrase";
      method.aes_gcm.state.keys = "key_provider.pbkdf2.state";
      state = {
        method = "method.aes_gcm.state";
        enforced = true;
      };
      plan = {
        method = "method.aes_gcm.state";
        enforced = true;
      };
    };
  };

  variable.state_passphrase = {
    type = "string";
    sensitive = true;
  };

  variable.pbs_password = {
    type = "string";
    sensitive = true;
  };

  variable.pbs_encryption_key = {
    type = "string";
    sensitive = true;
  };

  variable.images = {
    description = "Host name to local qcow2 disk image or LXC tarball path, set only while creating a guest";
    type = "map(string)";
    default = { };
  };

  provider.proxmox.endpoint = "https://${hypervisor.fqdn}:8006/";

  data.proxmox_virtual_environment_vms.existing.node_name = hypervisor.name;

  data.proxmox_virtual_environment_containers.existing.node_name = hypervisor.name;

  resource.proxmox_virtual_environment_file.image = {
    for_each = tf "var.images";
    node_name = hypervisor.name;
    datastore_id = "local";
    content_type = tf ''${isQcow2} ? "import" : "vztmpl"'';
    source_file = {
      path = tf "each.value";
      file_name = "${tf "each.key"}.${tf ''${isQcow2} ? "qcow2" : "tar.xz"''}";
    };
  };

  resource.proxmox_virtual_environment_container = lib.mapAttrs (name: h: {
    node_name = hypervisor.name;
    vm_id = h.guestId;
    unprivileged = true;
    start_on_boot = true;
    features.nesting = true;

    initialization.hostname = name;

    operating_system = {
      template_file_id = image name ''""'';
      type = "nixos";
    };

    cpu.cores = h.lxc.cores;

    memory = {
      dedicated = h.lxc.memory;
      inherit (h.lxc) swap;
    };

    disk = {
      datastore_id = h.lxc.storage;
      size = h.lxc.disk;
    };

    network_interface = {
      name = "eth0";
      bridge = "vmbr0";
      firewall = true;
    };

    lifecycle = {
      # Proxmox only lets a root@pam password login pass devices through, so infra create sets them with pct
      ignore_changes = [ "operating_system[0].template_file_id" "device_passthrough" ];
      prevent_destroy = isStateful h;
      precondition = exists name h;
    };
  }) containers;

  resource.proxmox_virtual_environment_vm = lib.mapAttrs (name: h: {
    inherit name;
    node_name = hypervisor.name;
    vm_id = h.guestId;
    on_boot = true;
    bios = "seabios";
    scsi_hardware = "virtio-scsi-single";
    agent.enabled = true;
    operating_system.type = "l26";

    cpu = {
      cores = h.vm.cores;
      sockets = h.vm.sockets;
      type = "x86-64-v2-AES";
    };

    memory.dedicated = h.vm.memory;

    # terranix strips nulls, but the provider requires every key of this object
    network_device = tf (''[{ bridge = "vmbr0", model = "virtio", firewall = true, disconnected = false, ''
      + "enabled = null, mac_address = null, mtu = null, queues = null, rate_limit = null, trunks = null, vlan_id = null }]");

    serial_device = [{ device = "socket"; }];

    disk = [{
      interface = "scsi0";
      datastore_id = h.vm.storage;
      import_from = image name "null";
      size = h.vm.disk;
      iothread = true;
      discard = "on";
      ssd = true;
    }];

    lifecycle = {
      ignore_changes = [ "disk[0].iothread" "disk[0].discard" "disk[0].ssd" "network_device" "serial_device" "description" "boot_order" ];
      prevent_destroy = isStateful h;
      precondition = exists name h;
    };
  }) vms;

  resource.proxmox_storage_directory = {
    local = {
      id = "local";
      path = "/var/lib/vz";
      content = [ "vztmpl" "iso" "backup" "import" ];
      shared = false;
    };

    backups = {
      id = "backups";
      path = "/tank/backups";
      content = [ "images" "backup" ];
      shared = false;
    };
  };

  resource.proxmox_storage_zfspool = {
    local-zfs = {
      id = "local-zfs";
      zfs_pool = "rpool/data";
      content = [ "images" "rootdir" ];
      thin_provision = true;
    };

    tank = {
      id = "tank";
      zfs_pool = "tank";
      content = [ "images" "rootdir" ];
      thin_provision = false;
    };

    vmpool = {
      id = "vmpool";
      zfs_pool = "vmpool";
      content = [ "images" "rootdir" ];
      thin_provision = false;
    };
  };

  resource.proxmox_storage_pbs.pbs = {
    id = "pbs";
    server = hostsInfo.hosts.pbs.targetHost;
    datastore = "backups";
    username = "backup@pbs";
    password = tf "var.pbs_password";
    encryption_key = tf "var.pbs_encryption_key";
    fingerprint = "15:c7:b0:53:15:f7:ce:78:3c:c8:6b:7a:d5:48:0c:70:47:25:07:c1:5c:b4:66:3d:e5:96:79:4c:f9:75:d3:cd";
    content = [ "backup" ];

    # Proxmox never returns these, and a changed encryption_key forces a replacement
    lifecycle.ignore_changes = [ "password" "encryption_key" ];
  };

  resource.proxmox_backup_job = {
    weekly-local = backupJob // {
      id = "weekly-local";
      schedule = "sat 04:00";
      storage = "backups";
      prune_backups = {
        keep-last = "1";
        keep-weekly = "1";
        keep-monthly = "1";
      };
    };

    weekly-pbs = backupJob // {
      id = "weekly-pbs";
      schedule = "sun 01:00";
      storage = "pbs";
      repeat_missed = true;
      notes_template = "{{guestname}}";
      prune_backups.keep-all = "1";
    };
  };
}
