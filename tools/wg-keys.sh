usage() {
  cat >&2 <<EOF
usage: wg-keys <command>
  psk [peer...]         new preshared keys for the given peers, or for all peers
  peer <name>           new keypair for a peer, updates its publicKey in hosts.nix
  server                new keypair for the server, updates serverKey in hosts.nix
  config <name> [--qr]  wg-quick config for a peer, optionally as a QR code
EOF
  exit 1
}

cd "$(git rev-parse --show-toplevel)"

client_file=secrets/mcg-vpn.yml
server_file=secrets/dns/wireguard-private

vpn="$(nix eval --json .#hosts --apply 'h: {
  inherit (h.vpn) cidr endpoint pskFile serverKey peers;
  dns = h.hosts.dns.targetHost;
  routes = [ h.vpn.cidr h.guestNet.cidr h.lan.cidr ];
}')"
psk_file="secrets/$(jq -r .pskFile <<<"$vpn")"

die() { echo "$*" >&2; exit 1; }

require_peer() {
  jq -e --arg p "$1" '.peers | has($p)' <<<"$vpn" >/dev/null || die "no peer '$1' in vpn.peers"
}

ensure_file() {
  local file="$1" content="$2"
  [ -f "$file" ] && return
  local tmp
  tmp="$(mktemp)"
  printf '%s\n' "$content" | sops encrypt --filename-override "$file" > "$tmp"
  mv "$tmp" "$file"
}

sops_set() {
  printf '"%s"' "$3" | sops set --value-stdin "$1" "$2"
}

cmd_psk() {
  local peers=("$@")
  [ ${#peers[@]} -gt 0 ] || mapfile -t peers < <(jq -r '.peers | keys[]' <<<"$vpn")
  ensure_file "$psk_file" 'wg-psk: {}'
  for p in "${peers[@]}"; do
    require_peer "$p"
    sops_set "$psk_file" "[\"wg-psk\"][\"$p\"]" "$(wg genpsk)"
    echo "rotated psk for $p"
  done
}

cmd_peer() {
  local p="${1:-}"
  [ -n "$p" ] || die "usage: peer <name>"
  require_peer "$p"
  local priv pub
  priv="$(wg genkey)"
  pub="$(wg pubkey <<<"$priv")"
  sops_set "$client_file" "[\"mcg-vpn\"][\"$p\"]" "$priv"
  sed -i -E "s|^(\s*$p\s*=\s*\{ id = [0-9]+; publicKey = \")[^\"]*(\";)|\1$pub\2|" hosts.nix
  grep -q "$pub" hosts.nix || die "could not update $p in hosts.nix, set its publicKey to $pub"
  echo "new keypair for $p"
}

cmd_server() {
  local priv pub tmp
  priv="$(wg genkey)"
  pub="$(wg pubkey <<<"$priv")"
  tmp="$(mktemp)"
  printf '%s\n' "$priv" | sops encrypt --filename-override "$server_file" \
    --input-type binary --output-type binary > "$tmp"
  mv "$tmp" "$server_file"
  sed -i -E "s|^(\s*serverKey = \")[^\"]*(\";)|\1$pub\2|" hosts.nix
  grep -q "$pub" hosts.nix || die "could not update serverKey in hosts.nix, set it to $pub"
  echo "new server keypair, every peer needs the new config"
}

cmd_config() {
  local p="${1:-}" qr="${2:-}"
  [ -n "$p" ] || die "usage: config <name> [--qr]"
  require_peer "$p"
  local priv psk
  priv="$(sops decrypt --extract "[\"mcg-vpn\"][\"$p\"]" "$client_file" 2>/dev/null)" \
    || die "no private key for $p in $client_file, run 'peer $p' first"
  psk="$(sops decrypt --extract "[\"wg-psk\"][\"$p\"]" "$psk_file" 2>/dev/null)" \
    || die "no psk for $p in $psk_file, run 'psk $p' first"
  local conf
  conf="$(jq -r --arg p "$p" --arg priv "$priv" --arg psk "$psk" '
    (.cidr | split("/")[0] | split(".")[:3] | join(".")) as $prefix |
    "[Interface]",
    "PrivateKey = \($priv)",
    "Address = \($prefix).\(.peers[$p].id)/24",
    "DNS = \(.dns)",
    "",
    "[Peer]",
    "PublicKey = \(.serverKey)",
    "PresharedKey = \($psk)",
    "AllowedIPs = \(.routes | join(", "))",
    "Endpoint = \(.endpoint)",
    "PersistentKeepalive = 25"' <<<"$vpn")"
  if [ "$qr" = "--qr" ]; then
    qrencode -t ansiutf8 <<<"$conf"
  else
    printf '%s\n' "$conf"
  fi
}

cmd="${1:-}"
shift || true
case "$cmd" in
  psk) cmd_psk "$@" ;;
  peer) cmd_peer "$@" ;;
  server) cmd_server ;;
  config) cmd_config "$@" ;;
  *) usage ;;
esac
