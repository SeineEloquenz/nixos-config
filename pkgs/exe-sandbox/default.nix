# Runs one Windows program under Proton in a sandbox: its own prefix, its
# folder read-only, nothing else of the user's unless shared, and no network,
# X11, gamepads or anything else it is not given.
{
  gameSandbox,
  writeShellApplication,
  writeText,
  coreutils,
  gawk,
  systemd,
}:

let
  offline = gameSandbox.fhs.app "exe-sandbox";
  online = gameSandbox.fhs.appNet "exe-sandbox";

  # In the sandbox: make the prefix on first use (any verb but runinprefix
  # fills it), then run the program from its read-only folder.
  runScript = writeText "exe-sandbox-run.sh" ''
    set -euo pipefail
    export STEAM_COMPAT_DATA_PATH=$SBX_DATA/compat STEAM_COMPAT_CLIENT_INSTALL_PATH=$SBX_DATA/steam
    mkdir -p "$STEAM_COMPAT_DATA_PATH" "$STEAM_COMPAT_CLIENT_INSTALL_PATH"
    if [ ! -f "$STEAM_COMPAT_DATA_PATH/pfx/system.reg" ]; then
      echo "exe-sandbox: preparing a new prefix in $SBX_DATA" >&2
      python3 "$PROTON/proton" getcompatpath / >/dev/null
    fi
    cd /app
    exe=$1
    shift
    exec python3 "$PROTON/proton" runinprefix "Z:\\app\\$exe" "$@"
  '';
in
writeShellApplication {
  name = "exe-sandbox";
  runtimeInputs = [ coreutils gawk systemd ];
  text = ''
    usage() {
      cat <<'EOF'
    usage: exe-sandbox [options] program.exe [arguments]

      --name NAME      the prefix to use (default: the program's name); one per program
      --share DIR      also show DIR to the program, read-only (repeatable)
      --share-rw DIR   also show DIR to the program, writable (repeatable)
      --net            allow the network (off by default)
      --x11            allow X11 (by default only Wayland: X11 lets a program
                       read other X11 programs' windows and keys)
      --no-audio       no sound (the audio socket also gives the microphone)
      --no-gpu         no GPU (software rendering only)
      --pad            gamepads (Sony pads' raw HID and joystick event nodes)
      --reset          delete the prefix first

    The program's own folder is shown read-only at Z:\app. Prefixes live in
    ''${XDG_DATA_HOME:-~/.local/share}/exe-sandbox/NAME. A shared folder keeps
    its path. Paths with spaces cannot be shared.
    EOF
    }

    name="" net=0 x11=0 audio=1 gpu=1 pad=0 reset=0
    shares=()
    while [ "$#" -gt 0 ]; do
      case "$1" in
        --name) name=''${2:?--name needs a name}; shift 2 ;;
        --share) shares+=("--ro-bind" "$(realpath -e "''${2:?--share needs a folder}")"); shift 2 ;;
        --share-rw) shares+=("--bind" "$(realpath -e "''${2:?--share-rw needs a folder}")"); shift 2 ;;
        --net) net=1; shift ;;
        --x11) x11=1; shift ;;
        --no-audio) audio=0; shift ;;
        --no-gpu) gpu=0; shift ;;
        --pad) pad=1; shift ;;
        --reset) reset=1; shift ;;
        -h|--help) usage; exit 0 ;;
        --) shift; break ;;
        -*) echo "unknown option $1" >&2; usage >&2; exit 2 ;;
        *) break ;;
      esac
    done
    if [ "$#" -lt 1 ]; then usage >&2; exit 2; fi

    exe=$(realpath -e "$1")
    shift
    case "''${exe,,}" in *.exe|*.msi|*.bat) ;; *) echo "$exe is not a .exe, .msi or .bat" >&2; exit 2 ;; esac
    dir=$(dirname "$exe")
    file=$(basename "$exe")
    for p in "$dir" "''${shares[@]}"; do
      case "$p" in *[[:space:]]*) echo "cannot share a path with spaces: $p" >&2; exit 2 ;; esac
    done
    if [ -z "$name" ]; then
      name=''${file%.*}
      name=$(printf '%s' "''${name,,}" | tr -c '[:alnum:]._-' '-')
    fi
    case "$name" in ""|.*|*/*) echo "bad prefix name: $name" >&2; exit 2 ;; esac

    root=''${XDG_DATA_HOME:-$HOME/.local/share}/exe-sandbox
    data=$root/$name
    if [ "$reset" = 1 ] && [ -d "$data" ]; then
      echo "exe-sandbox: deleting the prefix $data"
      rm -rf -- "$data"
    fi
    mkdir -p "$data/home"
    case "$dir/" in "$data"/*|"$root"/*) echo "run programs from outside $root" >&2; exit 2 ;; esac
    SBX_DATA=$data
    cd "$data"
    ${gameSandbox.prelude}

    # Every device and folder the program gets.
    dev=(--ro-bind "$dir" /app)
    for ((i = 0; i < ''${#shares[@]}; i += 2)); do
      dev+=("''${shares[i]}" "''${shares[i+1]}" "''${shares[i+1]}")
    done
    if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]; then
      dev+=(--bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY")
    fi
    if [ "$x11" = 1 ]; then
      # The wrapper binds the X socket itself; the cookie may be outside /tmp.
      if [ -n "''${XAUTHORITY:-}" ] && [ -f "$XAUTHORITY" ]; then dev+=(--ro-bind "$XAUTHORITY" "$XAUTHORITY"); fi
    else
      dev+=(--tmpfs /tmp/.X11-unix --unsetenv DISPLAY --unsetenv XAUTHORITY --setenv PROTON_ENABLE_WAYLAND 1)
    fi
    if [ "$audio" = 1 ] && [ -S "$XDG_RUNTIME_DIR/pulse/native" ]; then
      dev+=(--bind "$XDG_RUNTIME_DIR/pulse/native" "$XDG_RUNTIME_DIR/pulse/native")
    fi
    if [ "$gpu" = 1 ]; then
      dev+=(--dev-bind /dev/dri /dev/dri)
    fi
    if [ -e /dev/ntsync ]; then dev+=(--dev-bind /dev/ntsync /dev/ntsync); fi
    if [ "$pad" = 1 ]; then
      ${gameSandbox.devices}
      # shellcheck disable=SC2206
      dev+=($SBX_HIDRAW $SBX_INPUT)
    fi
    SBX_DEVICES="''${dev[*]}"
    export SBX_DEVICES

    if [ "$net" = 1 ]; then fhs=${online}/bin/exe-sandbox-net; else fhs=${offline}/bin/exe-sandbox-offline; fi
    exec systemd-run --user --scope --collect -q --unit "exe-sandbox-$name-$$" -- \
      "$fhs" ${runScript} "$file" "$@"
  '';

  meta = {
    description = "Run a Windows program under Proton in an isolated sandbox";
    platforms = [ "x86_64-linux" ];
  };
}
