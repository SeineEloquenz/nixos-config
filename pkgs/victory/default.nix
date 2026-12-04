{
  lib,
  buildFHSEnv,
  pkgsCross,
  llvmPackages,
  proton-ge-bin,
  writeShellScriptBin,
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

  mingw = pkgsCross.mingwW64.buildPackages;

  # Never expose the user manager's bus, it would let the sandbox start units outside it.
  systemdShims = [
    (writeShellScriptBin "systemd-run" ''
      while [ "$#" -gt 0 ] && [ "$1" != -- ]; do shift; done
      shift
      exec "$@"
    '')
    # kill -1 is confined to the sandbox only because of unsharePid.
    (writeShellScriptBin "systemctl" ''
      case " $* " in
        *" kill "*) exec kill -KILL -1 ;;
        *" is-active "*) exit 1 ;;
      esac
    '')
  ];

  fhs = name: args: buildFHSEnv ({
    inherit name;

    targetPkgs = pkgs: (with pkgs; [
      git curl cacert unzip gnutar xz gzip python3 pkg-config ninja glslang
      gnumake flex bison gcc rustup wine64Packages.minimal
      util-linux procps gawk which file

      llvmPackages.clang-unwrapped llvmPackages.lld llvmPackages.llvm
      mingw.gcc mingw.binutils

      xorgproto libdrm libx11 libxcb libxrandr libxshmfence libxext libxfixes libxxf86vm
      wayland wayland-scanner wayland-protocols
      zlib zstd expat elfutils libdisplay-info
    ]);

    multiPkgs = pkgs: with pkgs; [
      glibc libx11 libxcursor libxi libxrandr libxext libxfixes libxcomposite
      libxinerama libxrender libxkbcommon wayland
      vulkan-loader libdrm libgbm libglvnd
      freetype fontconfig gnutls openldap
      alsa-lib libpulseaudio SDL2 udev dbus
    ];

    extraOutputsToInstall = [ "dev" ];

    unsharePid = true;
    unshareIpc = true;
    unshareUts = true;
    privateTmp = true;

    profile = ''
      export PATH=${lib.makeBinPath systemdShims}:$PATH
      export PROTON=${proton-ge-bin.steamcompattool}
      export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
      export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
      unset DBUS_SESSION_BUS_ADDRESS SSH_AUTH_SOCK GNUPGHOME
    '';
  } // args // {
    extraBwrapArgs = [
      "--tmpfs /home" "--tmpfs /root" "--tmpfs /run" "--tmpfs /var"
      "--tmpfs /mnt" "--tmpfs /media" "--tmpfs /srv" "--tmpfs /opt" "--tmpfs /boot"
      "--tmpfs /nix/var" "--ro-bind /sys /sys"
      "--dev /dev"
      ''--bind "$VICTORY_DATA" "$VICTORY_DATA"''
      ''--setenv HOME "$VICTORY_DATA/home"''
    ] ++ args.extraBwrapArgs;
  });

  online = fhs "victory-online" {
    extraBwrapArgs = [ "--tmpfs /tmp/.X11-unix" ];
  };

  offline = fhs "victory-offline" {
    unshareNet = true;
    extraBwrapArgs = [
      "--dev-bind /dev/dri /dev/dri"
      "--dev-bind-try /dev/input /dev/input"
      "--dev-bind-try /dev/ntsync /dev/ntsync"
      "$VICTORY_HIDRAW"
      ''--dir "$XDG_RUNTIME_DIR"''
      ''--bind-try "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY"''
      ''--bind-try "$XDG_RUNTIME_DIR/pulse/native" "$XDG_RUNTIME_DIR/pulse/native"''
      ''--ro-bind-try "$XAUTHORITY" "$XAUTHORITY"''
      ''--ro-bind "$VICTORY_GAME" /game''
      "--setenv GAME /game"
    ];
  };
in
writeShellApplication {
  name = "victory";
  runtimeInputs = [ coreutils gawk systemd gnutar zstd findutils ];
  text = ''
    data=''${VICTORY_DATA:-''${XDG_DATA_HOME:-$HOME/.local/share}/victory}
    conf=''${XDG_CONFIG_HOME:-$HOME/.config}/victory/game
    mkdir -p "$data/home"
    export VICTORY_DATA=$data
    cd "$data"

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
        VICTORY_GAME=$(cat "$conf")
        if [ ! -f "$VICTORY_GAME/game_scarlett_master.exe" ]; then echo "no game_scarlett_master.exe in $VICTORY_GAME"; exit 1; fi
        export VICTORY_GAME
        # An empty name would bind all of XDG_RUNTIME_DIR, session bus and keyring included.
        export WAYLAND_DISPLAY=''${WAYLAND_DISPLAY:-none} XAUTHORITY=''${XAUTHORITY:-/none}
        VICTORY_HIDRAW=
        for d in /dev/hidraw*; do
          if [ -e "$d" ]; then VICTORY_HIDRAW+=" --dev-bind $d $d"; fi
        done
        export VICTORY_HIDRAW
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
