# Sandboxed build and launcher for larp (a Windows-only fork of VIctory), run
# under Proton. The source is pinned to a reviewed commit (flake input larp-src);
# only move the pin after reviewing the diff.
#
# No code of larp's runs with the network: it is built and its prefix made in
# the `build` sandbox; the `online` one only runs pinned downloads, rustup and
# `cargo fetch`. Everything it can load besides its own code (DLLs from mods\
# and mfg\, a winmm.dll proxy, Streamline, trainers) is kept off.
{
  gameSandbox,
  larp-src,
  writeShellApplication,
  writeText,
  directx-shader-compiler,
  coreutils,
  gawk,
  systemd,
  gnutar,
  zstd,
  findutils,
}:

let
  # ed3d31d: reviewed 2026-12-07 as its diff from iceboerg00/larp-amd a02f916
  # (reviewed 2026-12-06, itself the larp source zip 1c2a608 plus AMD fixes
  # and ports from Darner). It lacks larp-amd's 22 own AMD commits.
  # a8d0dee: ed3d31d..a8d0dee (144 commits) scanned 2026-12-07 for network,
  # process, loader, dependency, build-script and launcher changes; none found.
  # 21c1c03: a8d0dee..21c1c03 (36 commits, no Cargo or build.rs changes, repo
  # moved to larpcity/larp) scanned 2026-12-07 for network, process, loader,
  # dependency, build-script and launcher changes; none found.
  # a832093: 21c1c03..a832093 (253 commits, with the v1.2.4 merge) reviewed
  # 2026-12-08: the new crates are mimalloc 0.1.52 and libmimalloc-sys 0.1.49
  # (checksums as on crates.io), build.rs only reorders its shader jobs, and no
  # network, process, loader or library-loading code was added outside tests.
  # 2b581cc: a832093..2b581cc (1153 commits, with 44b6a8d and #5459) reviewed
  # 2026-12-12. No new crates, and build.rs only adds a git lookup of the
  # commit and a PATH lookup of dxc. The new achievements record is local and
  # the DNS changes only harden blocked lookups. New DLL lookups (MFG Unlocker
  # and OptiScaler) are in larp's own folder, which the play script refuses.
  # No new variable names a path or DLL, and safe mode only turns things off.
  #
  # Upstream larpcity/larp was blocked on GitHub on 2026-12-16 (DMCA), so the
  # source is the flake input `larp-src`: a snapshot of that 2b581cc tree,
  # identical to the earlier fetchFromGitHub output, in the owner's own forge
  # and fetched over SSH when the flake is evaluated, with the evaluating
  # user's key. Its commit and hash are in flake.lock.
  src = larp-src;

  online = gameSandbox.fhs.online "larp";
  build = gameSandbox.fhs.build "larp";
  play = gameSandbox.fhs.play "larp";
  playX11 = gameSandbox.fhs.playX11 "larp";
  playOpen = gameSandbox.fhs.playOpen "larp";

  # Pinned downloads (as VIctory-xmem's setup.sh pins them), the toolchain
  # rust-toolchain.toml names, and the crates Cargo.lock names. Nothing of the
  # source runs: neither rustup nor `cargo fetch` builds anything.
  fetchScript = writeText "larp-fetch.sh" ''
    set -euo pipefail
    deps=$SBX_DATA/deps
    mkdir -p "$deps"
    fetch() {
      curl -fsSL --retry 3 -o "$3.part" "$1"
      echo "$2  $3.part" | sha256sum -c --quiet
      mv "$3.part" "$3"
    }
    if [ ! -d "$deps/msvc/VC" ]; then
      echo "fetching the Windows SDK"
      fetch https://github.com/Jake-Shadle/xwin/releases/download/0.10.0/xwin-0.10.0-x86_64-unknown-linux-musl.tar.gz \
        d870eb4b2f390878af6da1ccd3cf321d22fcb72720984853b4be732ae597fc88 "$deps/xwin.tar.gz"
      tar -xzf "$deps/xwin.tar.gz" -C "$deps" --strip-components 1 --wildcards '*/xwin'
      # Visual Studio 17.14.47. xwin checks every payload against the package
      # manifest but downloads that manifest unchecked, so it is pinned into
      # xwin's cache under the name xwin looks for.
      vs=https://download.visualstudio.microsoft.com/download/pr/818333a1-5ddd-4c7f-90ab-8c5c9d9fe944
      fetch "$vs/ed3b9b0dbf7910ab676d62db93031fe6709954463e9da2d13c1bd62f36328991/VisualStudio.17.Release.chman" \
        14ccdd4929aa08b2a381f35cb19b2fd65242db2fa2a7dd387c595b817a7ed99b "$deps/vs.chman"
      mkdir -p "$deps/xwin-cache/dl"
      fetch "$vs/f026598c793676fad0c8dfd413108f108123689687c6f04063d6d8119c11bcb4/VisualStudio.vsman" \
        bd78f6c7cb9edc1e9247ef071a42c47fb0a5fe5c5636a118744c8388d801dae1 \
        "$deps/xwin-cache/dl/pkg_manifest_f026598c793676fad0c8dfd413108f108123689687c6f04063d6d8119c11bcb4.vsman"
      "$deps/xwin" --accept-license --cache-dir "$deps/xwin-cache" --manifest "$deps/vs.chman" \
        splat --use-winsysroot-style --preserve-ms-arch-notation --output "$deps/msvc" >/dev/null
      rm -rf "$deps/xwin-cache" "$deps/xwin.tar.gz" "$deps/xwin" "$deps/vs.chman"
    fi
    if [ ! -f "$deps/dxc/dxil.dll" ]; then
      echo "fetching DXC (dxil.dll)"
      fetch https://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.9.2609/dxc_2026_09_29.zip \
        ad31b1fc8443175d204f77a611fdb3ef2ec42759bdc2f1167368de24a4a7e7f1 "$deps/dxc.zip"
      unzip -q -o -j "$deps/dxc.zip" 'bin?x64?dxcompiler.dll' 'bin?x64?dxil.dll' -d "$deps/dxc" || [ -f "$deps/dxc/dxil.dll" ]
      rm "$deps/dxc.zip"
    fi
    # AMD's signed FidelityFX runtime (FSR 4 on the cards that have it, else
    # FSR 3.1), at the commit of FidelityFX-SDK v2.4.0. Kept in deps, not
    # beside larp.exe: the play script points LARP_FSR_PATH here.
    if [ ! -f "$deps/fsr/amd_fidelityfx_framegeneration_dx12.dll" ]; then
      echo "fetching AMD's FidelityFX runtime"
      mkdir -p "$deps/fsr"
      sdk=https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/raw/7539ae8b6568ad29ed78a753404351daf3b5cca7/Kits/FidelityFX/signedbin
      fetch "$sdk/amd_fidelityfx_loader_dx12.dll" \
        e2191d3c0828be45eb8affd4e3ec0378f2293adc345b772a7170edcf3b021ecb "$deps/fsr/amd_fidelityfx_loader_dx12.dll"
      fetch "$sdk/amd_fidelityfx_upscaler_dx12.dll" \
        aad4fccccb29084a655f9a4f9f613bd22c8c03fb4a0f8840148cc6543b4ccace "$deps/fsr/amd_fidelityfx_upscaler_dx12.dll"
      fetch "$sdk/amd_fidelityfx_framegeneration_dx12.dll" \
        e6843252f58b0341a0d80f6a20bc0d840643ee95bc48c22cac08745344577bb6 "$deps/fsr/amd_fidelityfx_framegeneration_dx12.dll"
    fi
    # AMD's FSR 4.1.1 runtime for GE-Proton's amdxc64.dll, as listed in GE-Proton's upscaler manifest.
    if [ ! -f "$deps/fsr4/amdxcffx64.dll" ]; then
      echo "fetching AMD's FSR 4 runtime"
      mkdir -p "$deps/fsr4"
      fetch https://loathingkernel.github.io/proton-upscalers/amdxcffx64_v4.1.1_398EA93C15D554EFB7ECE1F4CD057554.xz \
        5de9b6d9f5475a0f2622e4cbce88cde46c68929d9bd0bbc353c70056997bb771 "$deps/fsr4/amdxcffx64.dll.xz"
      xz -dc "$deps/fsr4/amdxcffx64.dll.xz" > "$deps/fsr4/amdxcffx64.dll.part"
      echo "4e7dc37aebea3a90e3d3cc43e24cb2b54176b2535315f20dbe63b3b7cfc56b1e  $deps/fsr4/amdxcffx64.dll.part" | sha256sum -c --quiet
      mv "$deps/fsr4/amdxcffx64.dll.part" "$deps/fsr4/amdxcffx64.dll"
      rm "$deps/fsr4/amdxcffx64.dll.xz"
    fi
    cd "$SBX_DATA/src"
    echo "fetching the Rust toolchain and crates"
    rustup toolchain install >/dev/null
    # Nixpkgs' rustup points the toolchain's binaries at a loader by absolute
    # path, inside this folder: after the folder moves they no longer start.
    if ! cargo --version >/dev/null 2>&1; then
      echo "the Rust toolchain does not start (folder moved?): reinstalling it"
      toolchain=$(rustup show active-toolchain | cut -d' ' -f1)
      rustup toolchain uninstall "$toolchain" >/dev/null
      rustup toolchain install >/dev/null
    fi
    cargo fetch --locked -q
  '';

  buildScript = writeText "larp-build.sh" ''
    set -euo pipefail
    sdk=$SBX_DATA/deps/msvc
    cd "$SBX_DATA/src"
    export CARGO_BUILD_TARGET=x86_64-pc-windows-msvc
    export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER=lld-link
    export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS="-C target-cpu=x86-64-v3 -Clink-arg=/winsysroot:$sdk"
    export CC_x86_64_pc_windows_msvc=clang-cl CXX_x86_64_pc_windows_msvc=clang-cl AR_x86_64_pc_windows_msvc=llvm-lib
    export CFLAGS_x86_64_pc_windows_msvc="--target=x86_64-pc-windows-msvc -Wno-unused-command-line-argument -fuse-ld=lld-link -winsysroot $sdk"
    export CXXFLAGS_x86_64_pc_windows_msvc="$CFLAGS_x86_64_pc_windows_msvc"
    # Linux dxc with the open-source validator (libdxil.so) signs the replacement shaders.
    export DXC=${directx-shader-compiler}/bin/dxc
    echo "building larp"
    cargo build --offline --locked --release -p larp -j "$(nproc)"
  '';

  # Proton makes and fills the prefix (DXVK, vkd3d-proton) on any verb but
  # runinprefix; getcompatpath then only runs winepath.
  prefixScript = writeText "larp-prefix.sh" ''
    set -euo pipefail
    export STEAM_COMPAT_DATA_PATH=$SBX_DATA/compat STEAM_COMPAT_CLIENT_INSTALL_PATH=$SBX_DATA/steam
    mkdir -p "$STEAM_COMPAT_DATA_PATH" "$STEAM_COMPAT_CLIENT_INSTALL_PATH"
    echo "preparing the Proton prefix"
    python3 "$PROTON/proton" getcompatpath / >/dev/null
    # FidelityFX frame generation does not start on the Windows 10 build a
    # prefix reports, so larp.exe alone is told Windows 11.
    python3 "$PROTON/proton" runinprefix reg add 'HKCU\Software\Wine\AppDefaults\larp.exe' \
      /v Version /t REG_SZ /d win11 /f >/dev/null
  '';

  playScript = writeText "larp-play.sh" ''
    set -euo pipefail
    win() { printf 'Z:%s' "''${1//\//\\}"; }
    export STEAM_COMPAT_DATA_PATH=$SBX_DATA/compat STEAM_COMPAT_CLIENT_INSTALL_PATH=$SBX_DATA/steam
    mkdir -p "$SBX_DATA/cache" "$SBX_DATA/saves"

    # Nothing but larp's own code. larp loads DLLs from folders beside it
    # (mods\, mfg\, fsr\, dittosr\, dlss\, streamline\), a winmm.dll proxy
    # beside it, DLLs by bare name (found beside it first), and from paths
    # in LARP_* variables; LARP_NO_MODS covers only mods\. So: no inherited
    # variable that names a path, DLL or hook, and no DLL or such folder
    # where larp looks.
    for v in $(compgen -e); do
      case "$v" in
        LARP_*PATH*|LARP_*DLL*|LARP_*DIR*|LARP_*EXE*|LARP_MFG*|LARP_STREAMLINE*|LARP_AFTERMATH*|LARP_PIX*|\
        LARP_HOST_NAME|LARP_TRAINER|LARP_SHADER_REPLACE|DARNER_TRAINER|DARNER_*PATH*|DARNER_*DIR*)
          unset "$v" ;;
      esac
    done
    export LARP_NO_MODS=1
    # runinprefix does not set Proton's overrides: without them Wine's own
    # DXGI answers, vkd3d-proton finds no matching adapter and the host GPU
    # device fails (0x80070057). The prefix's DLLs are DXVK's and vkd3d-proton's.
    export WINEDLLOVERRIDES="''${WINEDLLOVERRIDES:+$WINEDLLOVERRIDES;}dxgi,d3d9,d3d10core,d3d11,d3d12,d3d12core=n,b"
    LARP_GAME_DIR=$(win "''${GAME:-/game}")
    LARP_CACHE_DIR=$(win "$SBX_DATA/cache") LARP_DATA_DIR=$(win "$SBX_DATA/saves") LARP_DXIL=$(win "$SBX_DATA/deps/dxc/dxil.dll")
    export LARP_GAME_DIR LARP_CACHE_DIR LARP_DATA_DIR LARP_DXIL
    # AMD's FidelityFX runtime, the three pinned DLLs fetched by setup, for FSR.
    # Without them larp has no FSR; the folder is checked, not trusted blindly.
    if [ -f "$SBX_DATA/deps/fsr/amd_fidelityfx_loader_dx12.dll" ]; then
      LARP_FSR_PATH=$(win "$SBX_DATA/deps/fsr")
      export LARP_FSR_PATH
      # FSR upscaling with AMD's frame generation, 2x; each can be overridden
      # from the environment (LARP_FRAME_GENERATION=off turns it off).
      export LARP_UPSCALER=''${LARP_UPSCALER:-fsr}
      export LARP_FRAME_GENERATOR=''${LARP_FRAME_GENERATOR:-fsr}
      export LARP_FRAME_GENERATION=''${LARP_FRAME_GENERATION:-2x}
    fi
    # Not PROTON_FSR4_UPGRADE, which makes Proton download the runtime at every start.
    ffx4=$SBX_DATA/deps/fsr4/amdxcffx64.dll
    sys32=$STEAM_COMPAT_DATA_PATH/pfx/drive_c/windows/system32
    if [ -f "$ffx4" ] && ! cmp -s "$ffx4" "$sys32/amdxcffx64.dll"; then
      cp "$ffx4" "$sys32/amdxcffx64.dll"
    fi
    if [ -f "$sys32/amdxcffx64.dll" ]; then
      export FSR4_UPGRADE=''${FSR4_UPGRADE:-1}
    fi

    export VKD3D_CONFIG=''${VKD3D_CONFIG:-pipeline_library_app_cache}
    dstorage=$(( $(nproc) * 2 / 3 ))
    dstorage=$(( dstorage < 4 ? 4 : dstorage > 16 ? 16 : dstorage ))
    export LARP_DSTORAGE_WORKERS=''${LARP_DSTORAGE_WORKERS:-$dstorage}
    export LARP_DSTORAGE_STAGING_MB=''${LARP_DSTORAGE_STAGING_MB:-128}
    export LARP_DSTORAGE_CACHE_GB=''${LARP_DSTORAGE_CACHE_GB:-64}
    if [ "''${LARP_RADV_TRANSFER_QUEUE:-0}" = 1 ]; then
      export RADV_EXPERIMENTAL=''${RADV_EXPERIMENTAL:+$RADV_EXPERIMENTAL,}transfer_queue
    fi

    exe=''${SBX_EXE:-$SBX_DATA/src/target/x86_64-pc-windows-msvc/release/larp.exe}
    bin=$(dirname "$exe")
    pfx=$STEAM_COMPAT_DATA_PATH/pfx/drive_c
    local=$pfx/users/steamuser/AppData/Local
    refuse() { echo "larp: refusing to start, $1 would be loaded into the game; remove it" >&2; exit 1; }
    # Wine resolves names without regard to case, so every check here must too.
    icase() {
      local p=$1 part e b found
      local -a parts
      IFS=/ read -ra parts <<< "$2"
      for part in "''${parts[@]}"; do
        found=
        for e in "$p"/*; do
          b=''${e##*/}
          if [ -e "$e" ] && [ "''${b,,}" = "''${part,,}" ]; then found=$e; break; fi
        done
        if [ -z "$found" ]; then return 1; fi
        p=$found
      done
      printf '%s' "$p"
    }
    for d in "$bin" "$(dirname "$bin")"; do
      for f in "$d"/*; do
        b=''${f##*/}
        case "''${b,,}" in
          *.dll|*.asi|mods|mfg|mfg-unlocker|fsr|dittosr|dlss|streamline) refuse "$f" ;;
        esac
      done
    done
    for p in larp/mods larp/mfg larp/mfg-unlocker darner/mfg darner/mfg-unlocker; do
      if f=$(icase "$local" "$p"); then refuse "$f"; fi
    done
    if f=$(icase "$pfx" "program files/microsoft pix"); then refuse "$f"; fi
    cd "$bin"
    exec python3 "$PROTON/proton" runinprefix "$(win "$exe")" "$@"
  '';
in
writeShellApplication {
  name = "larp";
  runtimeInputs = [ coreutils gawk systemd gnutar zstd findutils ];
  text = ''
    # larp steam: for a Steam shortcut (Target larp, Launch Options steam).
    # `larp play` with X11 (Steam's Remote Play records a game's X window), run
    # as a child of Steam so that Steam ties the window to the game. The sandbox
    # copes with Steam's own FHS root (its symlinks are not masked). Remote Play
    # captures video from inside the game's process, which the sandbox blocks,
    # so streaming needs LARP_NO_SANDBOX=1 in the Launch Options.
    # LARP_STEAM_SERVICE=1: the old way, `larp play` as a user service on the
    # host, stopped when Steam stops this.
    if [ "''${1:-}" = steam ]; then
      shift
      export LARP_X11=''${LARP_X11:-1}
      # Stay in Steam's scope, which it tracks (no memory cap of ours either).
      export LARP_NO_SCOPE=''${LARP_NO_SCOPE:-1}
      if [ "''${LARP_STEAM_SERVICE:-0}" != 1 ]; then exec "$0" play "$@"; fi
      unit=larp-steam-$$
      trap 'systemctl --user stop "$unit.service" 2>/dev/null || true; exit 143' TERM INT HUP
      # LARP_X11=1 unless set to 0: Steam records a game's X11 window for Remote
      # Play, and the Wayland-only sandbox has none.
      inner=(systemd-run --user --wait --collect -q --unit "$unit" -E WAYLAND_DISPLAY \
        -E "LARP_X11=''${LARP_X11:-1}" -E DISPLAY -E XAUTHORITY -- "$0" play "$@")
      gamescope=/run/wrappers/bin/gamescope
      if [ "''${LARP_GAMESCOPE:-0}" = 1 ] && [ -x "$gamescope" ]; then
        # Steam's Remote Play records a game's X11 window, and the Wayland-only
        # sandbox has none. gamescope, run as an X11 window of its own under
        # Steam (SDL on X11), is that window; the game draws into the Wayland
        # socket it exposes (WAYLAND_DISPLAY, passed on by systemd-run -E).
        read -ra gsargs <<< "''${LARP_GAMESCOPE_ARGS:--f -W 2560 -H 1440}"
        SDL_VIDEODRIVER=x11 "$gamescope" "''${gsargs[@]}" --expose-wayland -- "''${inner[@]}" &
      else
        "''${inner[@]}" &
      fi
      code=0
      wait $! || code=$?
      exit "$code"
    fi

    data=''${LARP_DATA:-''${XDG_DATA_HOME:-$HOME/.local/share}/larp}
    conf=''${XDG_CONFIG_HOME:-$HOME/.config}/larp/game
    mkdir -p "$data/home"
    SBX_DATA=$data
    start=$PWD
    cd "$data"
    ${gameSandbox.prelude}

    avail=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
    total=$(awk '/MemTotal/{print int($2/1024)}' /proc/meminfo)
    mode=''${1:-}
    shift || true

    capped() {
      systemd-run --user --scope --collect -q --unit "larp-$1-$$" \
        -p "MemoryMax=$((avail * 9 / 20))M" -p MemorySwapMax=4G -- nice -n 12 "''${@:2}"
    }
    built() { [ -f src/target/x86_64-pc-windows-msvc/release/larp.exe ]; }

    case "$mode" in
      setup)
        # The pinned source, fresh; an earlier build's target/ is kept for cargo to reuse.
        rm -rf src.new
        cp -r --no-preserve=mode ${src} src.new
        if [ -d src/target ]; then mv src/target src.new/target; fi
        rm -rf src
        mv src.new src
        echo ${src} > src/.nix-rev
        capped fetch ${online}/bin/larp-online ${fetchScript}
        capped build ${build}/bin/larp-build ${buildScript}
        capped prefix ${build}/bin/larp-build ${prefixScript}
        echo "done: write your game folder's path to $conf, then run larp play"
        ;;
      build)
        if [ "$(cat src/.nix-rev 2>/dev/null)" != ${src} ]; then echo "source missing or out of date: run larp setup"; exit 1; fi
        capped build ${build}/bin/larp-build ${buildScript}
        ;;
      export)
        # The built game and a launcher for hosts without Nix, see bazzite.sh.
        if ! built; then echo "not built: run larp setup"; exit 1; fi
        out=$(cd "$start" && realpath "''${1:-.}")
        stage=$(mktemp -d)
        trap 'rm -rf "$stage"' EXIT
        mkdir -p "$stage/bin" "$stage/deps"
        cp src/target/x86_64-pc-windows-msvc/release/larp.exe "$stage/bin/"
        for d in dxc fsr fsr4; do
          if [ -d "deps/$d" ]; then cp -r "deps/$d" "$stage/deps/"; fi
        done
        install -m 755 ${./bazzite.sh} "$stage/larp"
        install -m 644 ${playScript} "$stage/play.sh"
        install -m 644 ${prefixScript} "$stage/prefix.sh"
        install -m 644 ${./shortcut.py} "$stage/shortcut.py"
        echo ${src.rev} > "$stage/REV"
        file=$out/larp-bazzite-${builtins.substring 0 7 src.rev}.tar.zst
        tar --zstd -cf "$file" -C "$stage" larp play.sh prefix.sh shortcut.py REV bin deps
        echo "wrote $file"
        ;;
      shell)
        capped shell ${build}/bin/larp-build -c 'cd src 2>/dev/null; exec bash'
        ;;
      shell-online)
        capped shell ${online}/bin/larp-online -c 'cd src 2>/dev/null; exec bash'
        ;;
      play|run)
        if ! built || [ ! -d compat/pfx ]; then echo "not set up: run larp setup"; exit 1; fi
        if [ ! -f "$conf" ]; then echo "write the path of your game folder to $conf"; exit 1; fi
        SBX_GAME=$(cat "$conf")
        if [ ! -f "$SBX_GAME/game_scarlett_master.exe" ]; then echo "no game_scarlett_master.exe in $SBX_GAME"; exit 1; fi
        export SBX_GAME
        ${gameSandbox.devices}
        # play: the game with larp's defaults and any `larp run` options given;
        # run: larp.exe with exactly the arguments given (inspect, translate, ...).
        if [ "$mode" = play ]; then
          set -- run 'Z:\game\game_scarlett_master.exe' --execute "$@"
        fi
        keep_free=''${KEEP_FREE:-$(( total <= 18432 ? 2048 : 8192 ))}
        cap=$(( avail - keep_free < 2048 ? 2048 : avail - keep_free ))
        sandbox=${play}/bin/larp-offline
        if [ "''${LARP_X11:-0}" = 1 ]; then sandbox=${playX11}/bin/larp-offline-x11; fi
        if [ "''${LARP_NO_SANDBOX:-0}" = 1 ]; then
          echo "larp: running WITHOUT the sandbox (LARP_NO_SANDBOX=1)" >&2
          sandbox=${playOpen}/bin/larp-open
        fi
        code=0
        # A stop on purpose (Steam's Stop, Ctrl+C) kills the game, and larp then
        # takes the run for a crash and starts Safe Mode (windowed, no frame
        # generation, a Series S profile) next time. The signal only notes the
        # stop; the marker is cleared once the game is gone. A real crash sends
        # no signal here, so it still arms Safe Mode.
        stopped=0
        trap 'stopped=1' TERM INT HUP
        if [ "''${LARP_NO_SCOPE:-0}" = 1 ]; then
          # Under Steam: its launcher puts the game in its own systemd scope
          # (app-steam-app<id>-<pid>.scope) and tracks the game's processes and
          # windows by it. A scope of ours would take the game out of it, and
          # Remote Play would find no process, no window and no video.
          systemd-inhibit --what=sleep:idle --who=larp --why="game running" \
            "$sandbox" ${playScript} "$@" || code=$?
        else
          systemd-inhibit --what=sleep:idle --who=larp --why="game running" \
            systemd-run --user --scope --collect -q --unit "larp-$mode-$$" \
            -p "MemoryMax=''${cap}M" -p MemorySwapMax=2G -- \
            "$sandbox" ${playScript} "$@" || code=$?
        fi
        trap - TERM INT HUP
        if [ "$stopped" = 1 ]; then rm -f cache/safe-mode.marker; fi
        if [ "$mode" = play ] && [ -n "$(ls -A saves 2>/dev/null)" ]; then
          backups=''${XDG_STATE_HOME:-$HOME/.local/state}/larp-saves
          mkdir -p "$backups"
          chmod 700 "$backups"
          tar --zstd -cf "$backups/saves-$(date +%Y%m%d-%H%M%S).tar.zst" saves
          find "$backups" -maxdepth 1 -name 'saves-*.tar.zst' | sort -r | tail -n +$(( ''${LARP_SAVES_KEEP:-20} + 1 )) | xargs -r rm --
          echo "saves backed up to $backups"
        fi
        exit "$code"
        ;;
      *)
        echo "usage: larp setup | build | export [dir] | steam | play [larp run options] [-- title args] | run <larp.exe args> | shell | shell-online"
        exit 1
        ;;
    esac
  '';

  meta = {
    description = "Sandboxed build and launcher for larp (a VIctory fork) under Proton";
    platforms = [ "x86_64-linux" ];
  };
}
