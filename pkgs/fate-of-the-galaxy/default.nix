{
  lib,
  buildFHSEnv,
  appimageTools,
  knossosnet,
  writeShellScript,
  makeDesktopItem,
  fetchurl,
  jq,
}:

let
  pname = "fate-of-the-galaxy";
  modId = "FotG_R";

  icon = fetchurl {
    url = "https://fsnebula.global.ssl.fastly.net/storage/51/23/2dc6404993df28959398c4bd3d9e6500c4093ac751d2c9d23ca380191b33.png";
    hash = "sha256-USMtxkBJk98olZOYxL09nmUAxAk6x1HSydI8o4AZGzM=";
  };

  desktopItem = makeDesktopItem {
    name = pname;
    desktopName = "Star Wars: Fate of the Galaxy";
    comment = "Star Wars space combat game built on FreeSpace Open";
    exec = pname;
    icon = pname;
    categories = [ "Game" ];
  };

  # Quick launch closes Knossos even when the mod is missing, so fall back to
  # the regular launcher until FotG has been installed from Nebula.
  launcher = writeShellScript "${pname}-launcher" ''
    settings="''${XDG_CONFIG_HOME:-$HOME/.config}/KnossosNET/settings.json"
    base=$(${lib.getExe jq} -r '.basePath // empty' "$settings" 2>/dev/null)

    if [ -n "$base" ] && grep -qsE '"id": *"${modId}"' "$base"/*/mod.json; then
      exec ${lib.getExe knossosnet} -playmod ${modId} "$@"
    fi
    exec ${lib.getExe knossosnet} "$@"
  '';
in
# FSO engine builds are downloaded by Knossos as generic Linux AppImages,
# so run the launcher in an FHS env with the usual AppImage libraries.
buildFHSEnv (appimageTools.defaultFhsEnvArgs // {
  inherit pname;
  inherit (knossosnet) version;

  runScript = launcher;

  # fusermount is unusable inside the bubblewrap sandbox
  profile = ''
    export APPIMAGE_EXTRACT_AND_RUN=1
  '';

  extraInstallCommands = ''
    install -Dm444 -t $out/share/applications ${desktopItem}/share/applications/*.desktop
    install -Dm444 ${icon} $out/share/pixmaps/${pname}.png
  '';

  meta = {
    description = "Star Wars total conversion for FreeSpace Open, launched via Knossos.NET";
    homepage = "https://www.fateofthegalaxy.net/";
    license = lib.licenses.unfree;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
})
