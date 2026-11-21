{ lib
, stdenvNoCC
, python3
}:

stdenvNoCC.mkDerivation {
  pname = "gta-fix";
  version = "1.0.0";

  dontUnpack = true;

  buildInputs = [ python3 ];

  installPhase = ''
    install -Dm755 ${./fix.py} $out/bin/gta-fix
  '';

  meta = {
    description = "GTA5 Fix";
    mainProgram = "gta-fix";
    platforms = lib.platforms.linux;
  };
}
