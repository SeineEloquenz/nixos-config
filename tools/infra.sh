# Runs OpenTofu on the infra config, with `secrets` and `create` subcommands.
# Builds the config from the checkout it runs in, so it never applies a stale one.

tofu() {
  sops exec-env "$repo/secrets/infra/tofu.env" "$(printf '%q ' tofu "$@")"
}

# Writes each deSEC token from the tofu outputs to its sops file under secrets/.
write_secrets() {
  local secrets name file
  secrets=$(tofu output -json desec_secrets)
  cd "$repo"
  for name in $(jq -r 'keys[]' <<<"$secrets"); do
    file="secrets/$name"
    if [ -f "$file" ] && [ "$(sops decrypt "$file")" = "$(jq -j --arg n "$name" '.[$n]' <<<"$secrets")" ]; then
      continue
    fi
    mkdir -p "$(dirname "$file")"
    jq -j --arg n "$name" '.[$n]' <<<"$secrets" | sops encrypt --input-type binary --output-type json --filename-override "$file" /dev/stdin > "$file.tmp"
    mv "$file.tmp" "$file"
    git add --intent-to-add "$file"
    echo "wrote $file"
  done
}

# Builds a guest's image, creates the guest from it and seeds its pre-generated host key.
create() {
  if [ "$#" -ne 2 ]; then
    echo "Usage: infra create <guest> <host-key-file>"
    echo "  <host-key-file> is the pre-generated ed25519 private host key, with its"
    echo "  post-quantum age key next to it as <host-key-file>.age. Run"
    echo "  tools/add-host.sh first so its age recipient is in .sops.yaml and the"
    echo "  shared secret is re-encrypted, so the guest can decrypt on first boot."
    exit 1
  fi

  local name="$1" keyfile guest ip lxc vmid image build
  keyfile=$(cd "$start" && realpath -m -- "$2")

  if [ ! -f "$keyfile" ] || [ ! -f "$keyfile.pub" ] || [ ! -f "$keyfile.age" ]; then
    echo "host keys not found: ${keyfile}[.pub|.age]" >&2
    exit 1
  fi

  if ! guest=$(jq -ce --arg n "$name" '.[$n]' "$config/guests.json"); then
    echo "$name is not a vm or lxc guest in hosts.nix" >&2
    exit 1
  fi
  ip=$(jq -r .ip <<<"$guest")
  lxc=$(jq -r .lxc <<<"$guest")
  vmid=$(jq -r .vmid <<<"$guest")

  echo "Building image for $name..."
  build="$repo#nixosConfigurations.$name.config.system.build"
  if [ "$lxc" = true ]; then
    image=$(nix build --no-link --print-out-paths "$build.tarball")
    image=$(echo "$image"/tarball/*.tar.xz)
  else
    image=$(nix build --no-link --print-out-paths "$build.qcow2")/nixos.qcow2
  fi

  tofu apply -var "images={\"$name\"=\"$image\"}"

  echo "Removing uploaded image..."
  tofu apply -auto-approve -target "proxmox_virtual_environment_file.image[\"$name\"]" >/dev/null

  if [ "$lxc" = true ]; then
    local i=0 dev
    for dev in $(jq -r '.devices[]' <<<"$guest"); do
      echo "Passing $dev through to $name..."
      ssh "root@$hypervisor" pct set "$vmid" "-dev$i" "$dev,mode=0600"
      i=$((i + 1))
    done
    [ "$i" = 0 ] || ssh "root@$hypervisor" pct reboot "$vmid"
  fi

  local sshopts=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5)

  echo "Waiting for $name ($ip) to boot..."
  until ssh "${sshopts[@]}" "alexa@$ip" true 2>/dev/null; do sleep 3; done

  echo "Seeding host keys and rebooting $name..."
  scp "${sshopts[@]}" "$keyfile" "alexa@$ip:/tmp/hostkey"
  scp "${sshopts[@]}" "$keyfile.pub" "alexa@$ip:/tmp/hostkey.pub"
  scp "${sshopts[@]}" "$keyfile.age" "alexa@$ip:/tmp/hostkey.age"
  ssh "${sshopts[@]}" "alexa@$ip" "\
    sudo install -m600 /tmp/hostkey /etc/ssh/ssh_host_ed25519_key && \
    sudo install -m644 /tmp/hostkey.pub /etc/ssh/ssh_host_ed25519_key.pub && \
    sudo install -D -m600 /tmp/hostkey.age /var/lib/sops-nix/key.txt && \
    sudo rm -f /tmp/hostkey /tmp/hostkey.pub /tmp/hostkey.age"
  ssh "${sshopts[@]}" "alexa@$ip" sudo reboot || true

  echo "$name is rebooting with its real host key, sops decrypts on boot."
}

rbw unlocked 2>/dev/null || rbw unlock

start=$PWD
repo=$(git rev-parse --show-toplevel)
cd "$repo/infra"
config=$(nix build --no-link --print-out-paths "$repo#infra-config")
hypervisor=$(<"$config/hypervisor")
install -m644 "$config/config.tf.json" config.tf.json

# init keeps installed providers of the same version, so rebuilt ones would be ignored
rm -rf .terraform/providers .terraform.lock.hcl
tofu init -input=false >/dev/null

case "${1:-}" in
  secrets) write_secrets ;;
  create) shift; create "$@" ;;
  *) tofu "$@" ;;
esac
