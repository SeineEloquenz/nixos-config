{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  buildFHSEnv,
  appimageTools,
  writeShellScript,
  python312,
  jq,
  pkgs,
}:

let
  pname = "tribler";
  version = "8.4.3";
  # Tribler keeps its state in ~/.Tribler/<major>.0 (VERSION_SUBDIR, which is
  # only computed correctly inside the frozen app).
  stateSubdir = "8.0";

  # nixpkgs' tribler is broken: 8.x needs the libtorrent 1.2 Python API, but
  # nixpkgs only builds the 2.x bindings. Upstream's .deb is a cx_Freeze bundle
  # that ships its own Python and libtorrent, so run that instead.
  unpacked = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://github.com/Tribler/tribler/releases/download/v${version}/tribler_${version}_x64.deb";
      hash = "sha256-JgxhIobgwHR9WoPfic9HoHiDnWZdFKPjecgQ/P11wYY=";
    };

    nativeBuildInputs = [ dpkg python312 ];

    unpackPhase = "dpkg-deb -x $src .";

    # Privacy patch. The bundle ships the sources next to the frozen .pyc
    # files, so patch the source and recompile it over the frozen module.
    #
    # Not patched on purpose: the magnet preview passes hops=0 to
    # get_metainfo, but that maps 0 to the default hop count (`hops or
    # number_hops`), so it is already tunnelled. Forcing another value moves
    # the lookup into a different session and breaks magnet downloads.
    postPatch = ''
      src_dir=usr/share/tribler/tribler_source/tribler/core/libtorrent

      # start_lsd() force-enables Local Service Discovery on every session
      # (including anonymous ones), broadcasting infohashes on the LAN and
      # ignoring the `lsd` setting.
      substituteInPlace $src_dir/download_manager/download_manager.py \
        --replace-fail '            ltsession.start_lsd()' \
          '            if self.config.get("libtorrent/lsd"): ltsession.start_lsd()'

      # Upstream bug: a magnet preview (which the web UI always does) runs a
      # hidden upload-mode download and caches its add_torrent_params. Adding
      # the magnet then reuses those params, and start_handle only ever sets
      # upload_mode, never clears it, so the real download never requests a
      # piece. Clear the flag for normal downloads.
      substituteInPlace $src_dir/download_manager/download_manager.py \
        --replace-fail '            atp.flags |= lt.torrent_flags.upload_mode' \
          $'            atp.flags |= lt.torrent_flags.upload_mode\n        else:\n            atp.flags &= ~int(lt.torrent_flags.upload_mode)'

      python3.12 -c 'import py_compile, sys; py_compile.compile(sys.argv[1], cfile=sys.argv[2], dfile=sys.argv[1], doraise=True, invalidation_mode=py_compile.PycInvalidationMode.UNCHECKED_HASH)' \
        $src_dir/download_manager/download_manager.py \
        usr/share/tribler/lib/tribler/core/libtorrent/download_manager/download_manager.pyc
    '';

    installPhase = ''
      mkdir -p $out
      cp -r usr/share $out/
      runHook postInstall
    '';

    # Tribler doesn't fill in missing config keys, so a fresh install needs the
    # full default config before the privacy settings can be merged over it.
    # The bundle path goes last so the stdlib comes from python312.
    postInstall = ''
      python3.12 -I -c '
      import sys, json, importlib.util
      sys.path.append(sys.argv[1])
      spec = importlib.util.spec_from_file_location("tc", sys.argv[1] + "/tribler/tribler_config.pyc")
      m = importlib.util.module_from_spec(spec)
      spec.loader.exec_module(m)
      json.dump(m.DEFAULT_CONFIG, open(sys.argv[2], "w"), indent=4)
      ' $out/share/tribler/lib $out/share/tribler-default-config.json
    '';
  };

  # Settings enforced on every launch, so toggles in the UI can't weaken them.
  privacySettings = {
    libtorrent = {
      # Bind the non-anonymous session to loopback: anything that would bypass
      # the tunnels (a download with anonymity turned off) fails instead of
      # leaking the real IP.
      listen_interface = "127.0.0.1";
      upnp = false;
      natpmp = false;
      lsd = false;
      download_defaults = {
        anonymity_enabled = true;
        number_hops = 3;
        safeseeding_enabled = true;
      };
    };
    # These talk to peers or servers directly, not through tunnels: remote
    # search queries, popularity gossip, recommendation clicks, peer encounter
    # records and update checks (updates come from nix anyway).
    content_discovery_community.enabled = false;
    recommender.enabled = false;
    rendezvous.enabled = false;
    versioning.enabled = false;
    statistics = false;
    rss.enabled = false;

    # Not privacy: more parallel tunnel paths. Tribler builds one circuit per
    # active download, clamped to [min, max], so with few downloads only
    # min_circuits matters (default 3). Peers are spread across circuits, so
    # one slow relay throttles a smaller share of them.
    tunnel_community = {
      min_circuits = 8;
      max_circuits = 16;
    };
  };

  enforceSettings = writeShellScript "tribler-enforce-settings" ''
    conf="''${TSTATEDIR:-$HOME/.Tribler}/${stateSubdir}/configuration.json"
    mkdir -p "$(dirname "$conf")"
    [ -s "$conf" ] || install -m644 ${unpacked}/share/tribler-default-config.json "$conf"
    tmp=$(mktemp "$conf.XXXXXX")
    ${lib.getExe jq} --argjson p ${lib.escapeShellArg (builtins.toJSON privacySettings)} '. * $p' "$conf" > "$tmp" \
      && mv "$tmp" "$conf" || rm -f "$tmp"
  '';
in
buildFHSEnv (appimageTools.defaultFhsEnvArgs // {
  inherit pname version;

  targetPkgs = pkgs: (appimageTools.defaultFhsEnvArgs.targetPkgs pkgs) ++ (with pkgs; [
    gobject-introspection
    libayatana-appindicator
  ]);

  # The bundled PyGObject uses the host libgirepository, which doesn't search
  # the FHS /usr/lib; without typelibs the pystray tray icon import fails and
  # Tribler exits silently right after startup.
  profile = ''
    export GI_TYPELIB_PATH=${lib.makeSearchPath "lib/girepository-1.0" (map lib.getLib (with pkgs; [
      gobject-introspection
      glib
      gtk3
      pango
      gdk-pixbuf
      atk
      harfbuzz
      libayatana-appindicator
      libdbusmenu-gtk3
    ]))}
  '';

  # The frozen app resolves its resources relative to the working directory.
  runScript = writeShellScript "tribler-launcher" ''
    ${enforceSettings}
    cd ${unpacked}/share/tribler
    exec ./tribler "$@"
  '';

  extraInstallCommands = ''
    mkdir -p $out/share
    cp -r ${unpacked}/share/{applications,icons,metainfo,pixmaps} $out/share/
  '';

  meta = {
    description = "Decentralized P2P filesharing client based on the Bittorrent protocol";
    homepage = "https://www.tribler.org/";
    license = lib.licenses.gpl3;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
