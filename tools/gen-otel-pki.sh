#!/usr/bin/env bash
# Issue the fleet telemetry PKI: a private CA, a server certificate for obs, and a client
# certificate for every other fleet server. Certificates are public and land in files/otel/;
# private keys are written sops-encrypted, and the CA key is never deployed to any host.
#
# Rerunning reissues every leaf from the existing CA, which is how certificates are renewed.
# --new-ca replaces the CA itself and invalidates every certificate already deployed.
# Run inside `nix develop` (needs openssl + sops).
#
# Naming hosts issues client certificates for only those hosts and leaves everything else as is.
#
# Usage: tools/gen-otel-pki.sh [--new-ca | <host>...]
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"

ca_days=3650
leaf_days=730
server_host=obs
internal_domain=i.eloque.nz
public_name=otlp.eloque.nz

ca_key=secrets/otel-ca-key.pem
ca_crt=files/otel/ca.pem

for b in openssl sops nix-instantiate; do
  command -v "$b" >/dev/null || { echo "missing: $b (run inside 'nix develop')" >&2; exit 1; }
done

new_ca=0
[ "${1:-}" = "--new-ca" ] && new_ca=1 && shift
only=("$@")
[ "$new_ca" = 1 ] && [ "${#only[@]}" != 0 ] && { echo "--new-ca reissues every host, it takes no host names" >&2; exit 1; }

umask 077
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

rows() {
  nix-instantiate --eval --strict --raw -E '
    let
      lib.mapAttrs = f: s:
        builtins.listToAttrs (map (n: { name = n; value = f n s.${n}; }) (builtins.attrNames s));
      hosts = (import ./hosts.nix { inherit lib; }).hosts;
      srv = builtins.filter (n: (hosts.${n}.class or "foreign") == "server") (builtins.attrNames hosts);
    in builtins.concatStringsSep "\n" (map (n: n + " " + hosts.${n}.targetHost) srv)'
}

encrypt_to() {
  mkdir -p "$(dirname "$2")"
  sops encrypt --input-type binary --output-type json --filename-override "$2" "$1" > "$2"
}

sign() {
  local host="$1" ext="$2" out="$3"
  openssl ecparam -name prime256v1 -genkey -noout -out "$tmp/$host.key"
  openssl req -new -key "$tmp/$host.key" -subj "/CN=$host" -out "$tmp/$host.csr"
  openssl x509 -req -in "$tmp/$host.csr" -CA "$ca_crt" -CAkey "$tmp/ca.key" \
    -set_serial "0x$(openssl rand -hex 16)" -days "$leaf_days" -sha256 \
    -extfile "$ext" -out "$out" 2>/dev/null
}

mkdir -p files/otel

if [ "$new_ca" = 1 ] || [ ! -f "$ca_key" ]; then
  [ -f "$ca_key" ] && echo "replacing the CA — every certificate already deployed stops working"
  openssl ecparam -name prime256v1 -genkey -noout -out "$tmp/ca.key"
  openssl req -x509 -new -key "$tmp/ca.key" -sha256 -days "$ca_days" \
    -subj "/CN=eloque fleet telemetry CA" \
    -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
    -addext "keyUsage=critical,keyCertSign,cRLSign" \
    -out "$ca_crt"
  encrypt_to "$tmp/ca.key" "$ca_key"
  echo "ca      $ca_crt (${ca_days}d)"
else
  sops decrypt --input-type binary --output-type binary "$ca_key" > "$tmp/ca.key"
fi

mapfile -t rows < <(rows)

server_ip=""
for row in "${rows[@]}"; do
  [ "${row%% *}" = "$server_host" ] && server_ip="${row#* }"
done
[ -n "$server_ip" ] || { echo "no '$server_host' server in hosts.nix" >&2; exit 1; }

printf '%s\n' \
  "basicConstraints=critical,CA:FALSE" \
  "keyUsage=critical,digitalSignature,keyEncipherment" \
  "extendedKeyUsage=serverAuth" \
  "subjectAltName=DNS:$server_host,DNS:$server_host.$internal_domain,DNS:$public_name,IP:$server_ip" \
  > "$tmp/server.ext"

if [ "${#only[@]}" = 0 ]; then
  sign "$server_host" "$tmp/server.ext" "files/otel/$server_host-server.pem"
  encrypt_to "$tmp/$server_host.key" "secrets/$server_host/otel-server-key.pem"
  echo "server  $server_host  $public_name / $server_host.$internal_domain / $server_ip"
fi

for row in "${rows[@]}"; do
  host="${row%% *}"
  [ "$host" = "$server_host" ] && continue
  [ "${#only[@]}" = 0 ] || [[ " ${only[*]} " == *" $host "* ]] || continue
  printf '%s\n' \
    "basicConstraints=critical,CA:FALSE" \
    "keyUsage=critical,digitalSignature,keyEncipherment" \
    "extendedKeyUsage=clientAuth" \
    "subjectAltName=DNS:$host,DNS:$host.$internal_domain" \
    > "$tmp/client.ext"
  sign "$host" "$tmp/client.ext" "files/otel/$host.pem"
  encrypt_to "$tmp/$host.key" "secrets/$host/otel-client-key.pem"
  echo "client  $host"
done
