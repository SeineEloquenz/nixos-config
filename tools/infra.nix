{ pkgs
, terranix
, hostsInfo
, acmeDomains
, dyndnsRecords
}:

let

  desec = (pkgs.terraform-providers.mkProvider {
    owner = "timofurrer";
    repo = "terraform-provider-desec";
    rev = "v0.6.3";
    hash = "sha256-+3Dh3GHSgGFLw0sGlex1Y7kxMfvR3K2bxcboXjWnDOs=";
    vendorHash = "sha256-peMRKmrFKClyWHTEYJlu05ho1VjF+B7hK1Sr7r+gqDc=";
    homepage = "https://registry.terraform.io/providers/timofurrer/desec";
    mkProviderGoModule = pkgs.buildGo127Module;
  }).overrideAttrs {
    patches = [ ./desec-cache.patch ];
  };

  tofu = pkgs.opentofu.withPlugins (p: [ p.bpg_proxmox desec ]);

  config = terranix.lib.terranixConfiguration {
    inherit pkgs;
    modules = [ ../infra ];
    extraArgs = { inherit hostsInfo acmeDomains dyndnsRecords; };
  };

in pkgs.writeShellApplication {
  name = "infra";
  runtimeInputs = [ tofu pkgs.sops pkgs.git pkgs.openssh pkgs.jq ];
  excludeShellChecks = [ "SC2029" ];
  text = ''
    start=$PWD
    repo=$(git rev-parse --show-toplevel)
    cd "$repo/infra"
    install -m644 ${config} config.tf.json

    tofu() {
      sops exec-env "$repo/secrets/infra/tofu.env" "$(printf '%q ' tofu "$@")"
    }

    # init keeps installed providers of the same version, so rebuilt ones would be ignored
    rm -rf .terraform/providers .terraform.lock.hcl
    tofu init -input=false >/dev/null

    if [ "''${1:-}" = secrets ]; then
      secrets=$(tofu output -json desec_secrets)
      cd "$repo"
      for name in $(jq -r 'keys[]' <<<"$secrets"); do
        file="secrets/$name"
        if [ -f "$file" ] && [ "$(sops decrypt "$file")" = "$(jq -j --arg n "$name" '.[$n]' <<<"$secrets")" ]; then
          continue
        fi
        jq -j --arg n "$name" '.[$n]' <<<"$secrets" | sops encrypt --input-type binary --output-type json --filename-override "$file" /dev/stdin > "$file.tmp"
        mv "$file.tmp" "$file"
        git add --intent-to-add "$file"
        echo "wrote $file"
      done
      exit
    fi

    if [ "''${1:-}" != create ]; then
      tofu "$@"
      exit
    fi

    if [ "$#" -ne 3 ]; then
      echo "Usage: infra create <node-name> <host-key-file>"
      echo "  <host-key-file> is the pre-generated ed25519 private host key. Run"
      echo "  tools/add-host.sh first so its age recipient is in .sops.yaml and the"
      echo "  shared secret is re-encrypted, so the node can decrypt on first boot."
      exit 1
    fi

    node="$2"
    keyfile=$(cd "$start" && realpath -m -- "$3")

    if [ ! -f "$keyfile" ] || [ ! -f "$keyfile.pub" ]; then
      echo "host key pair not found: ''${keyfile}[.pub]" >&2
      exit 1
    fi

    node_ip=$(nix eval --raw "$repo#hosts.hosts.$node.targetHost")

    echo "Building image for $node..."
    build="$repo#nixosConfigurations.$node.config.system.build"
    lxc=$(nix eval "$repo#hosts.hosts.$node" --apply 'h: h ? lxc')
    if [ "$lxc" = true ]; then
      image=$(nix build --no-link --print-out-paths "$build.tarball")
      image=$(echo "$image"/tarball/*.tar.xz)
    else
      image=$(nix build --no-link --print-out-paths "$build.qcow2")/nixos.qcow2
    fi

    tofu apply -var "images={\"$node\"=\"$image\"}"

    echo "Removing uploaded image..."
    tofu apply -auto-approve -target "proxmox_virtual_environment_file.image[\"$node\"]" >/dev/null

    if [ "$lxc" = true ]; then
      pve=root@rack-0.pve.${hostsInfo.internalDomain}
      vmid=''${node_ip##*.}
      i=0
      for dev in $(nix eval --raw "$repo#hosts.hosts.$node.lxc.devices" --apply 'builtins.concatStringsSep " "'); do
        echo "Passing $dev through to $node..."
        ssh "$pve" pct set "$vmid" "-dev$i" "$dev,mode=0600"
        i=$((i + 1))
      done
      [ "$i" = 0 ] || ssh "$pve" pct reboot "$vmid"
    fi

    sshopts=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5)

    echo "Waiting for $node ($node_ip) to boot..."
    until ssh "''${sshopts[@]}" "alexa@$node_ip" true 2>/dev/null; do sleep 3; done

    echo "Seeding host key and rebooting $node..."
    scp "''${sshopts[@]}" "$keyfile" "alexa@$node_ip:/tmp/hostkey"
    scp "''${sshopts[@]}" "$keyfile.pub" "alexa@$node_ip:/tmp/hostkey.pub"
    ssh "''${sshopts[@]}" "alexa@$node_ip" "\
      sudo install -m600 /tmp/hostkey /etc/ssh/ssh_host_ed25519_key && \
      sudo install -m644 /tmp/hostkey.pub /etc/ssh/ssh_host_ed25519_key.pub && \
      sudo rm -f /tmp/hostkey /tmp/hostkey.pub && \
      sudo reboot" || true

    echo "$node is rebooting with its real host key, sops decrypts on boot."
  '';
}
