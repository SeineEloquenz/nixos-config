{ lib
, makeWrapper
, runCommandLocal
, bc
, jq
, exiftool
, ... }:

runCommandLocal "photoloc" {
  script = ./change_location.sh;
  nativeBuildInputs = [ makeWrapper ];
} ''
  makeWrapper $script $out/bin/photoloc \
    --prefix PATH : ${lib.makeBinPath [ bc jq exiftool ]}
''
