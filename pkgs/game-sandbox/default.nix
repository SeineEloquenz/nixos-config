# Sandboxes for building and running console-title compatibility layers
# (VIctory-xmem, larp) under Proton. Not a package: `fhs` makes the bubblewrap
# environments, and `prelude` / `devices` are shell snippets for a launcher.
#
# A launcher sets SBX_DATA (the one host folder the sandbox may write; HOME
# lives in it), runs `prelude`, and for `play` also `devices` and SBX_GAME
# (the game folder, mounted read-only at /game).
{
  lib,
  buildFHSEnv,
  pkgsCross,
  llvmPackages,
  proton-ge-bin,
  libxkbcommon,
  writeShellScriptBin,
}:

let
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

  mkFhsWith = fixed: name: args: buildFHSEnv ({
    inherit name;

    targetPkgs = pkgs: (with pkgs; [
      git curl cacert unzip gnutar xz gzip python3 pkg-config ninja glslang
      gnumake flex bison gcc rustup wine64Packages.minimal
      util-linux procps gawk which file xkeyboard-config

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
      alsa-lib libpulseaudio SDL2 sdl3 udev dbus
    ];

    # Proton's Wine still starts 32-bit helpers (wineboot): multiPkgs only get
    # their i686 copies, and /lib/ld-linux.so.2, with this.
    multiArch = true;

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
    extraBwrapArgs = fixed ++ args.extraBwrapArgs;
  });

  mkFhs = mkFhsWith [
    "--tmpfs /home" "--tmpfs /root" "--tmpfs /run" "--tmpfs /var"
    "--tmpfs /mnt" "--tmpfs /media" "--tmpfs /srv" "--tmpfs /opt" "--tmpfs /boot"
    "--tmpfs /nix/var" "--ro-bind /sys /sys"
    "--dev /dev"
    # The wrapper binds every other top-level host directory read-write.
    "$SBX_MASK"
    # And all of the host /etc read-only: keep only what `prelude` resolves.
    "--tmpfs /.host-etc" "$SBX_ETC"
    ''--bind "$SBX_DATA" "$SBX_DATA"''
    ''--setenv HOME "$SBX_DATA/home"''
  ];

  # No isolation: the host's home, /tmp, /dev, IPC, processes and network. The
  # same Proton environment, nothing masked (see playOpen).
  mkFhsOpen = mkFhsWith [ ''--setenv HOME "$SBX_DATA/home"'' ];

  # No controlling terminal to inject keystrokes into, no capabilities.
  locked = [ "--new-session" "--cap-drop ALL" ];

  # Any program: every device and folder it gets is chosen by the launcher,
  # as bubblewrap arguments in SBX_DEVICES (word-split, so no spaces in paths).
  mkApp = name: net: mkFhs "${name}-${if net then "net" else "offline"}" ({
    extraBwrapArgs = [ ''--dir "$XDG_RUNTIME_DIR"'' "$SBX_DEVICES" ] ++ locked;
  } // (if net then {} else { unshareNet = true; }));
in
{
  fhs = rec {
    # Downloads: network, no devices, no display.
    online = name: mkFhs "${name}-online" {
      extraBwrapArgs = [ "--tmpfs /tmp/.X11-unix" ];
    };

    # Building and running untrusted build scripts: no network, no devices, no display.
    build = name: mkFhs "${name}-build" {
      unshareNet = true;
      extraBwrapArgs = [ "--tmpfs /tmp/.X11-unix" ] ++ locked;
    };

    # Playing: no network; the GPU, pads, the display and sound; the game read-only.
    play = name: mkFhs "${name}-offline" playArgs;

    # The same with the host IPC namespace, for LARP_X11=1 (X11 shared-memory images are SysV segments).
    playX11 = name: mkFhs "${name}-offline-x11" (playArgs // { unshareIpc = false; });

    # NOT a sandbox: Steam's Remote Play captures a game's video from inside the
    # process (its overlay library, shared memory, /tmp sockets, the process
    # tree), which every isolation above blocks. For LARP_NO_SANDBOX=1 only.
    playOpen = name: mkFhsOpen "${name}-open" {
      unsharePid = false;
      unshareIpc = false;
      unshareUts = false;
      privateTmp = false;
      # $SBX_XKB: SDL3 (Wine's route to evdev pads such as the 8BitDo) fails to load
      # against Proton's older libxkbcommon, see `devices`.
      extraBwrapArgs = [ "$SBX_XKB" ''--ro-bind "$SBX_GAME" /game'' "--setenv GAME /game" ];
    };

    playArgs = {
      unshareNet = true;
      extraBwrapArgs = [
        "--dev-bind /dev/dri /dev/dri"
        # The GPU's userspace drivers (Mesa, Vulkan ICDs), which the tmpfs on /run hides.
        "--ro-bind-try /run/opengl-driver /run/opengl-driver"
        "--ro-bind-try /run/opengl-driver-32 /run/opengl-driver-32"
        "--setenv VK_DRIVER_FILES /run/opengl-driver/share/vulkan/icd.d/radeon_icd.x86_64.json"
        "$SBX_XKB"
        "$SBX_INPUT"
        "--dev-bind-try /dev/ntsync /dev/ntsync"
        "$SBX_HIDRAW"
        ''--dir "$XDG_RUNTIME_DIR"''
        ''--bind-try "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY"''
        ''--bind-try "$XDG_RUNTIME_DIR/pulse/native" "$XDG_RUNTIME_DIR/pulse/native"''
        # Wayland only: X11 lets a program read other programs' windows and keys,
        # and its shared-memory images fail across the sandbox's own IPC namespace.
        "--tmpfs /tmp/.X11-unix --unsetenv DISPLAY --unsetenv XAUTHORITY --setenv PROTON_ENABLE_WAYLAND 1"
        # Empty unless LARP_X11=1 (see devices): the session's X socket and Wine on X11.
        "$SBX_X11"
        ''--ro-bind "$SBX_GAME" /game''
        "--setenv GAME /game"
      ] ++ locked;
    };

    # Any program, devices and folders chosen at run time: no network, and with it.
    app = name: mkApp name false;
    appNet = name: mkApp name true;
  };

  prelude = ''
    # Top-level host directories the sandbox has no use for (the FHS wrapper
    # would otherwise bind them read-write).
    SBX_MASK=
    for d in /*/; do
      d=''${d%/}
      # A symlink (Steam's own FHS root has /lib32, /libexec, /sbin) cannot take a mount.
      if [ -L "$d" ]; then continue; fi
      case "$d" in
        /bin|/boot|/dev|/etc|/home|/lib|/lib64|/nix|/opt|/proc|/root|/run|/srv|/sys|/tmp|/usr|/var) ;;
        *) SBX_MASK+=" --tmpfs $d" ;;
      esac
    done
    # Of the host /etc, only what a game or a download needs.
    SBX_ETC=
    for n in passwd group hosts host.conf nsswitch.conf resolv.conf localtime zoneinfo os-release \
             login.defs shells profiles fonts ssl/certs ca-certificates pki alsa asound.conf egl dconf; do
      if t=$(readlink -f "/etc/$n") && [ -e "$t" ]; then SBX_ETC+=" --ro-bind $t /.host-etc/$n"; fi
    done
    export SBX_DATA SBX_MASK SBX_ETC
  '';

  # ALL_INPUT=1 in the environment binds all of /dev/input.
  devices = ''
    # An empty name would bind all of XDG_RUNTIME_DIR, session bus and keyring included.
    export WAYLAND_DISPLAY=''${WAYLAND_DISPLAY:-none} XAUTHORITY=''${XAUTHORITY:-/none}
    SBX_HIDRAW=
    # Sony gamepads only (USB 0003 or Bluetooth 0005, vendor 054C, DualSense, Edge, DualShock 3 and 4): not headphones or other HID devices.
    for d in /dev/hidraw*; do
      if [ -e "$d" ] && grep -qiE '^HID_ID=000[35]:0000054C:0000(0CE6|0DF2|05C4|09CC|0268)' "/sys/class/hidraw/''${d##*/}/device/uevent" 2>/dev/null; then
        SBX_HIDRAW+=" --dev-bind $d $d"
      fi
    done
    # Joysticks only: a keyboard's event node would log every key on the system.
    # A pad plugged in during play is not seen.
    SBX_INPUT=
    if [ "''${ALL_INPUT:-0}" = 1 ]; then
      SBX_INPUT="--dev-bind-try /dev/input /dev/input"
    else
      for d in /dev/input/event* /dev/input/js*; do
        if [ -e "$d" ] && udevadm info -q property -n "$d" 2>/dev/null | grep -qx 'ID_INPUT_JOYSTICK=1'; then
          SBX_INPUT+=" --dev-bind $d $d"
        fi
      done
    fi
    # Wine's controller code uses SDL2, which is sdl2-compat over SDL3. Proton puts
    # its own, older libxkbcommon first on the library path, and SDL3 needs symbol
    # version V_1.10.0 from it: SDL then fails to load and no pad is found. Show
    # the system's in place of Proton's file (a symlink: bubblewrap binds files).
    SBX_XKB=
    if xkb=$(readlink -f ${proton-ge-bin.steamcompattool}/files/lib/x86_64-linux-gnu/libxkbcommon.so.0) && [ -f "$xkb" ]; then
      SBX_XKB="--ro-bind ${libxkbcommon}/lib/libxkbcommon.so.0 $xkb"
    fi
    # Opt-in X11: LARP_X11=1 binds the session's X socket (and auth file) and runs
    # Wine on X11, so that Steam has an X window to record for Remote Play. The
    # program can then read the session's other X windows and keys.
    SBX_X11=
    if [ "''${LARP_X11:-0}" = 1 ] && [ -n "''${DISPLAY:-}" ]; then
      xn=''${DISPLAY#*:}
      xn=''${xn%%.*}
      if [ -S "/tmp/.X11-unix/X$xn" ]; then
        SBX_X11="--ro-bind /tmp/.X11-unix/X$xn /tmp/.X11-unix/X$xn --setenv DISPLAY :$xn --setenv PROTON_ENABLE_WAYLAND 0"
        if [ -f "''${XAUTHORITY:-}" ]; then
          SBX_X11+=" --ro-bind $XAUTHORITY $XAUTHORITY --setenv XAUTHORITY $XAUTHORITY"
        fi
      fi
    fi
    export SBX_HIDRAW SBX_INPUT SBX_XKB SBX_X11
  '';
}
