usage() {
  cat >&2 <<EOF
usage: sops-keys <command>
  host <name>   create the host's age key on the host if missing and set its recipient
                in .sops.yaml, for a host that add-host.sh registered
  updatekeys    re-encrypt every secret to the recipients in .sops.yaml
  rotate        give every secret a new data key
EOF
  exit 1
}

die() { echo "$*" >&2; exit 1; }

cd "$(git rev-parse --show-toplevel)"

keyfile=/var/lib/sops-nix/key.txt

input_type() {
  if grep -q '"data": "ENC\[' "$1"; then echo binary; return; fi
  case "$1" in
    *.yml | *.yaml) echo yaml ;;
    *.env) echo dotenv ;;
    *.ini) echo ini ;;
    *) echo json ;;
  esac
}

cmd_updatekeys() {
  local f failed=0
  while IFS= read -r f; do
    sops updatekeys -y --input-type "$(input_type "$f")" "$f" >/dev/null 2>&1 \
      || { echo "updatekeys failed: $f" >&2; failed=1; }
  done < <(find secrets -type f | sort)
  return "$failed"
}

cmd_rotate() {
  local f t failed=0
  while IFS= read -r f; do
    t="$(input_type "$f")"
    sops rotate -i --input-type "$t" --output-type "$t" "$f" >/dev/null 2>&1 \
      || { echo "rotate failed: $f" >&2; failed=1; }
  done < <(find secrets -type f | sort)
  return "$failed"
}

cmd_host() {
  local host="${1:-}"
  [ -n "$host" ] || die "usage: host <name>"
  grep -qE "^  - &${host}_pq " .sops.yaml || die "no &${host}_pq anchor in .sops.yaml, run tools/add-host.sh first"

  local ip
  ip="$(nix eval --raw .#hosts --apply "h: h.hosts.\"$host\".targetHost")"

  local pub
  pub="$(ssh -o ConnectTimeout=10 "alexa@$ip" bash -s -- "$keyfile" <<'EOF'
set -e
key=$1
age=$(nix build --no-link --print-out-paths nixpkgs#age 2>/dev/null)/bin
if ! sudo test -e "$key"; then
  sudo install -d -m 700 "$(dirname "$key")"
  sudo sh -c "umask 077; $age/age-keygen -pq -o $key" 2>/dev/null
fi
sudo "$age/age-keygen" -y "$key"
EOF
)"
  [[ "$pub" == age1pq1* ]] || die "$host did not return a post-quantum public key"

  sed -i -E "s|^(  - &${host}_pq ).*$|\1$pub|" .sops.yaml

  cmd_updatekeys
  echo "$host: key in $keyfile, recipient ${host}_pq set"
}

cmd="${1:-}"
shift || true
case "$cmd" in
  host) cmd_host "$@" ;;
  updatekeys) cmd_updatekeys ;;
  rotate) cmd_rotate ;;
  *) usage ;;
esac
