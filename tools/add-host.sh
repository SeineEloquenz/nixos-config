#!/usr/bin/env bash
# Prepare a new host for provisioning: generate its ed25519 host key and its
# post-quantum age key (<keyfile>.age), and add the age key to .sops.yaml as a
# `keys:` anchor with a per-host rule (`^secrets/<host>/` -> admin+host).
# The host's block (services, targetHost, ...) must already exist in hosts.nix. Its
# own secrets then live under secrets/<host>/ and need no further .sops.yaml edits.
# Run inside `nix develop` (needs sops + age). Then hand the key to
# `nix run .#infra -- create`.
#
# Usage: tools/add-host.sh <host> [keyfile]   (keyfile defaults to ./keys/<host>)
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"

host="${1:-}"
[ -n "$host" ] || { echo "usage: $0 <host> [keyfile]" >&2; exit 1; }
keyfile="${2:-./keys/$host}"

for b in ssh-keygen sops age-keygen; do
  command -v "$b" >/dev/null || { echo "missing: $b (run inside 'nix develop')" >&2; exit 1; }
done
grep -qE "^[[:space:]]*$host = " hosts.nix \
  || { echo "no '$host = { ... }' block in hosts.nix — add the host entry first" >&2; exit 1; }
grep -qE "^  - &${host}_pq " .sops.yaml && { echo "$host already present in .sops.yaml" >&2; exit 1; }

if [ -f "$keyfile" ]; then
  echo "reusing existing key $keyfile"
else
  mkdir -p "$(dirname "$keyfile")"
  ssh-keygen -t ed25519 -N "" -C "$host" -f "$keyfile" >/dev/null
  echo "generated $keyfile"
fi

if [ ! -f "$keyfile.age" ]; then
  (umask 077; age-keygen -pq -o "$keyfile.age" 2>/dev/null)
  echo "generated $keyfile.age"
fi
age_pq="$(age-keygen -y "$keyfile.age")"

tmp="$(mktemp)"
awk -v host="$host" -v age_pq="$age_pq" '
  /^creation_rules:/ && !done {
    print "  - &" host "_pq " age_pq
    print
    print "  - path_regex: ^secrets/" host "/"
    print "    key_groups:"
    print "      - age:"
    print "          - *admin_pq"
    print "          - *" host "_pq"
    done = 1
    next
  }
  { print }
' .sops.yaml > "$tmp"
mv "$tmp" .sops.yaml
echo "added $host to .sops.yaml (anchor, ^secrets/$host/ rule)"

echo "next: put $host's secrets under secrets/$host/, then"
echo "      nix run .#infra -- create $host $keyfile"
