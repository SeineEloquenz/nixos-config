{
  gameSandbox,
  writeShellApplication,
  coreutils,
  gawk,
  systemd,
  gnutar,
  zstd,
  findutils,
}:

let
  repo = "https://github.com/lobomfz/VIctory-xmem";
  rev = "0fd7614bf0b5507e4d0dfb98b73cf8036b3ff641";

  online = gameSandbox.fhs.online "victory";
  offline = gameSandbox.fhs.play "victory";
in
writeShellApplication {
  name = "victory";
  runtimeInputs = [ coreutils gawk systemd gnutar zstd findutils ];
  text = ''
    data=''${VICTORY_DATA:-''${XDG_DATA_HOME:-$HOME/.local/share}/victory}
    conf=''${XDG_CONFIG_HOME:-$HOME/.config}/victory/game
    mkdir -p "$data/home"
    SBX_DATA=$data
    cd "$data"
    ${gameSandbox.prelude}

    avail=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
    total=$(awk '/MemTotal/{print int($2/1024)}' /proc/meminfo)
    mode=''${1:-}
    shift || true

    case "$mode" in
      setup|update|shell)
        case "$mode" in
          setup) script='[ -d src/.git ] || { git clone -q ${repo} src && git -C src checkout -q ${rev}; }; cd src && ./setup.sh "$@"' ;;
          update) script='cd src && ./update.sh "$@"' ;;
          shell) script='cd src 2>/dev/null; exec bash' ;;
        esac
        exec systemd-run --user --scope --collect -q --unit "victory-$mode-$$" \
          -p "MemoryMax=$((avail * 9 / 20))M" -p MemorySwapMax=4G -- \
          nice -n 12 ${online}/bin/victory-online -c "$script" victory "$@"
        ;;
      shaders|warm|play)
        if [ ! -d src/.git ]; then echo "not set up: run victory setup"; exit 1; fi
        if [ ! -f "$conf" ]; then echo "write the path of your game folder to $conf"; exit 1; fi
        SBX_GAME=$(cat "$conf")
        if [ ! -f "$SBX_GAME/game_scarlett_master.exe" ]; then echo "no game_scarlett_master.exe in $SBX_GAME"; exit 1; fi
        export SBX_GAME
        ALL_INPUT=''${VICTORY_ALL_INPUT:-''${ALL_INPUT:-0}}
        ${gameSandbox.devices}
        keep_free=''${KEEP_FREE:-$(( total <= 18432 ? 2048 : 8192 ))}
        cap=$(( avail - keep_free < 2048 ? 2048 : avail - keep_free ))
        code=0
        systemd-inhibit --what=sleep:idle --who=VIctory --why="game running ($mode)" \
          systemd-run --user --scope --collect -q --unit "victory-$mode-$$" \
          -p "MemoryMax=''${cap}M" -p MemorySwapMax=2G -- \
          ${offline}/bin/victory-offline -c 'cd src && exec ./run.sh "$@"' victory "$mode" "$@" || code=$?
        if [ "$mode" = play ] && [ -n "$(ls -A src/local/data 2>/dev/null)" ]; then
          backups=''${XDG_STATE_HOME:-$HOME/.local/state}/victory-saves
          mkdir -p "$backups"
          chmod 700 "$backups"
          tar --zstd -cf "$backups/saves-$(date +%Y%m%d-%H%M%S).tar.zst" -C src/local data
          find "$backups" -maxdepth 1 -name 'saves-*.tar.zst' | sort -r | tail -n +$(( ''${VICTORY_SAVES_KEEP:-20} + 1 )) | xargs -r rm --
          echo "saves backed up to $backups"
        fi
        exit "$code"
        ;;
      *)
        echo "usage: victory setup|update|shell|shaders|warm|play [args]"
        exit 1
        ;;
    esac
  '';

  meta = {
    description = "Sandboxed launcher for VIctory-xmem";
    homepage = repo;
    platforms = [ "x86_64-linux" ];
  };
}
