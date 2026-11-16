{ lib
, pkgs
}:

pkgs.stdenvNoCC.mkDerivation {
  pname = "gta-fix";
  version = "1.0.0";

  src = ./.;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  installPhase = ''
    mkdir -p $out/bin
    cp $src/fix.py $out/fix.py

    makeWrapper ${pkgs.python3}/bin/python3 \
      $out/bin/gta-fix \
      --add-flags "$out/fix.py"
  '';

  meta = {
    description = "GTA5 Fix";
    mainProgram = "gta-fix";
    platforms = pkgs.lib.platforms.linux;
  };
}
