{ stdenv
, python3
, ... }:

stdenv.mkDerivation {
  name = "wa-restore-exif";

  propagatedBuildInputs = [
    (python3.withPackages (ppkgs: with ppkgs; [
      piexif
    ]))
  ];

  dontUnpack = true;

  installPhase = "install -Dm755 ${./restore-exif.py} $out/bin/wa-restore-exif";
}
