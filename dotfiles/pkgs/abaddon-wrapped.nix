{ stdenv
, lib
, abaddon
, symlinkJoin
, makeWrapper
, alsaLib
, libpulseaudio
, ... }:

symlinkJoin {
  name = "abaddon";
  paths = [ abaddon ];
  buildInputs = [ makeWrapper ];
  postBuild = ''
    wrapProgram $out/bin/abaddon \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ alsaLib libpulseaudio ]}"
  '';
}
