#!/usr/bin/env bash
# Print `- &<host> <age-recipient>` lines for the keys: section of .sops.yaml,
# derived from each fleet server's public SSH host key (via ssh-to-age). Public data
# only. Run inside `nix develop` (needs ssh-to-age).
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"

command -v ssh-to-age >/dev/null || { echo "missing: ssh-to-age (nix develop)" >&2; exit 1; }

mapfile -t rows < <(nix eval --raw .#hosts --apply '
  info: builtins.concatStringsSep "\n" (map (n: "${n} ${info.hosts.${n}.targetHost}")
    (builtins.filter (n: info.hosts.${n}.class == "server") (builtins.attrNames info.hosts)))')

for row in "${rows[@]}"; do
  name="${row%% *}"; ip="${row#* }"
  age="$(timeout 6 ssh-keyscan -t ed25519 "$ip" 2>/dev/null | awk '/ssh-ed25519/{print $2, $3}' | ssh-to-age 2>/dev/null)"
  if [ -n "$age" ]; then
    printf '  - &%s %s\n' "$name" "$age"
  else
    printf '  # %s UNREACHABLE (%s)\n' "$name" "$ip"
  fi
done
