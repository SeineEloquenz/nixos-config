{ stdenvNoCC
, python3
}:

stdenvNoCC.mkDerivation {
  pname = "wa-restore-exif";
  version = "1.0.0";

  dontUnpack = true;

  buildInputs = [ (python3.withPackages (p: [ p.piexif ])) ];

  installPhase = ''
    install -Dm755 ${./restore-exif.py} $out/bin/wa-restore-exif
  '';

  meta.mainProgram = "wa-restore-exif";
}
