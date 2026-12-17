#!/usr/bin/env bash
# larp on a host without Nix, such as Bazzite, unpacked from `larp export`.
# Runs the same play.sh as the Nix launcher, with GE-Proton from Steam's
# compatibility tools, offline and without the rest of the home folder.
set -euo pipefail

data=$(dirname "$(readlink -f "$0")")
conf=${XDG_CONFIG_HOME:-$HOME/.config}/larp/game
home=$(readlink -f "$HOME")
export SBX_DATA=$data SBX_EXE=$data/bin/larp.exe
cd "$data"

win() { printf 'Z:%s' "${1//\//\\}"; }

find_proton() {
  if [ -n "${LARP_PROTON:-}" ]; then printf '%s' "$LARP_PROTON"; return; fi
  local d
  for d in "$home/.local/share/Steam/compatibilitytools.d" "$home/.steam/root/compatibilitytools.d" \
           /usr/share/steam/compatibilitytools.d /usr/local/share/steam/compatibilitytools.d; do
    for p in "$d"/GE-Proton*/proton; do
      if [ -f "$p" ]; then printf '%s\t%s\n' "$(basename "$(dirname "$p")")" "$(readlink -f "$(dirname "$p")")"; fi
    done
  done | sort -V | tail -n 1 | cut -f2
}

PROTON=$(find_proton)
if [ -z "$PROTON" ] || [ ! -f "$PROTON/proton" ]; then
  echo "larp: no GE-Proton found, install it with ProtonUp-Qt or set LARP_PROTON to its folder" >&2
  exit 1
fi
export PROTON

# Network off. Of the home folder only larp's data, and read-only the game,
# Proton and Steam's overlay libraries. Of the runtime folder only the display
# and sound sockets, as its session bus and systemd sockets would let the game
# start programs outside the sandbox.
sandboxed() {
  if [ "${LARP_NO_SANDBOX:-0}" = 1 ]; then
    echo "larp: running WITHOUT the sandbox (LARP_NO_SANDBOX=1)" >&2
    "$@"
    return
  fi
  if ! command -v bwrap >/dev/null; then
    echo "larp: bwrap is missing, LARP_NO_SANDBOX=1 runs without the sandbox" >&2
    exit 1
  fi
  local args=(--dev-bind / / --unshare-net --tmpfs "$home" --bind "$data" "$data"
    --setenv HOME "$data/home" --unsetenv XDG_CONFIG_HOME --unsetenv XDG_CACHE_HOME
    --unsetenv XDG_DATA_HOME --unsetenv XDG_STATE_HOME --unsetenv SSH_AUTH_SOCK
    --unsetenv DBUS_SESSION_BUS_ADDRESS --unsetenv DBUS_SYSTEM_BUS_ADDRESS)
  local steam d s
  steam=$(readlink -f "$home/.local/share/Steam" 2>/dev/null) || true
  if [ -n "$steam" ]; then
    for d in ubuntu12_32 ubuntu12_64; do
      if [ -d "$steam/$d" ]; then args+=(--ro-bind "$steam/$d" "$steam/$d"); fi
    done
  fi
  args+=(--ro-bind "$PROTON" "$PROTON")
  if [ -d /run/dbus ]; then args+=(--tmpfs /run/dbus); fi
  local rt=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
  if [ -d "$rt" ]; then
    args+=(--tmpfs "$rt")
    for s in "$rt"/wayland-* "$rt"/gamescope-* "$rt"/pipewire-0 "$rt"/pulse/native; do
      if [ -S "$s" ]; then args+=(--bind "$s" "$s"); fi
    done
  fi
  if [ -n "${XAUTHORITY:-}" ] && [ -f "$XAUTHORITY" ]; then args+=(--ro-bind "$XAUTHORITY" "$XAUTHORITY"); fi
  if [ -n "${GAME:-}" ]; then args+=(--ro-bind "$GAME" "$GAME"); fi
  bwrap "${args[@]}" -- "$@"
}

mode=${1:-}
shift || true
mkdir -p "$data/home"

case "$mode" in
  install)
    sandboxed bash "$data/prefix.sh"
    game=${1:-}
    if [ -z "$game" ]; then read -rp "path of the game folder (with game_scarlett_master.exe): " game; fi
    game=$(readlink -f "$game")
    if [ ! -f "$game/game_scarlett_master.exe" ]; then echo "no game_scarlett_master.exe in $game" >&2; exit 1; fi
    mkdir -p "$(dirname "$conf")"
    printf '%s\n' "$game" > "$conf"
    echo "larp $(cut -c1-7 REV) set up with $(basename "$PROTON")."
    exec "$0" shortcut
    ;;
  shortcut)
    # Steam rewrites shortcuts.vdf from memory when it exits.
    if pgrep -x steam >/dev/null; then
      read -rp "Steam must be closed to add the shortcut. Close it now? [y/N] " answer
      if [ "${answer,,}" != y ]; then echo "run $data/larp shortcut with Steam closed" >&2; exit 1; fi
      steam -shutdown >/dev/null 2>&1 &
      for _ in $(seq 60); do
        if ! pgrep -x steam >/dev/null; then break; fi
        sleep 1
      done
      if pgrep -x steam >/dev/null; then echo "Steam is still running" >&2; exit 1; fi
    fi
    python3 -I "$data/shortcut.py" "$home/.local/share/Steam" larp "$data/larp" "$data" play
    ;;
  play|run)
    if [ ! -f "$SBX_EXE" ] || [ ! -d compat/pfx ]; then echo "not set up: run $data/larp install" >&2; exit 1; fi
    if [ ! -f "$conf" ]; then echo "no game folder: run $data/larp install" >&2; exit 1; fi
    GAME=$(readlink -f "$(cat "$conf")")
    if [ ! -f "$GAME/game_scarlett_master.exe" ]; then echo "no game_scarlett_master.exe in $GAME" >&2; exit 1; fi
    export GAME
    if [ "$mode" = play ]; then
      set -- run "$(win "$GAME")\\game_scarlett_master.exe" --execute "$@"
    fi
    code=0
    # A stop on purpose (Steam's Stop) is not a crash, so it must not arm larp's Safe Mode.
    stopped=0
    trap 'stopped=1' TERM INT HUP
    sandboxed bash "$data/play.sh" "$@" || code=$?
    trap - TERM INT HUP
    if [ "$stopped" = 1 ]; then rm -f cache/safe-mode.marker; fi
    if [ "$mode" = play ] && [ -n "$(ls -A saves 2>/dev/null)" ]; then
      backups=${XDG_STATE_HOME:-$HOME/.local/state}/larp-saves
      mkdir -p "$backups"
      chmod 700 "$backups"
      tar --zstd -cf "$backups/saves-$(date +%Y%m%d-%H%M%S).tar.zst" saves
      find "$backups" -maxdepth 1 -name 'saves-*.tar.zst' | sort -r | tail -n +$(( ${LARP_SAVES_KEEP:-20} + 1 )) | xargs -r rm --
      echo "saves backed up to $backups"
    fi
    exit "$code"
    ;;
  *)
    echo "usage: larp install [game folder] | shortcut | play [larp run options] [-- title args] | run <larp.exe args>"
    exit 1
    ;;
esac
