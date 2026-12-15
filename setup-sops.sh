#!/usr/bin/env bash
# Create this laptop's post-quantum age keys for sops: a system key for sops-nix and a
# user key for home-manager. Existing keys are kept. The public keys land in
# keys/<host>.age.pub and keys/<host>-<user>.age.pub for adding to .sops.yaml.
set -euo pipefail
umask 077

repo="$(cd "$(dirname "$0")" && pwd)"
host="$(hostname)"
age="$(nix build --no-link --print-out-paths nixpkgs#age)/bin"

system_key=/var/lib/sops-nix/key.txt
user_key=~/.config/sops/age/keys.txt

if ! sudo test -e "$system_key"; then
  sudo install -d -m 700 "$(dirname "$system_key")"
  sudo sh -c "umask 077; $age/age-keygen -pq -o $system_key" 2>/dev/null
fi

mkdir -p "$(dirname "$user_key")"
if ! grep -q '^AGE-SECRET-KEY-PQ-1' "$user_key" 2>/dev/null; then
  tmp="$(mktemp -p /dev/shm)"
  rm "$tmp"
  "$age/age-keygen" -pq -o "$tmp" 2>/dev/null
  cat "$tmp" >> "$user_key"
  shred -u "$tmp"
fi

mkdir -p "$repo/keys"
system_pub="$(sudo "$age/age-keygen" -y "$system_key")"
printf '%s\n' "$system_pub" > "$repo/keys/$host.age.pub"
grep '^AGE-SECRET-KEY-PQ-1' "$user_key" | "$age/age-keygen" -y > "$repo/keys/$host-$(id -un).age.pub"
echo "wrote keys/$host.age.pub and keys/$host-$(id -un).age.pub"
