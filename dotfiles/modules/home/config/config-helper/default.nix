{ lib
, pkgs
, stdenv
, dotfilesDir
, cacheHost
, cacheUrl
}:

let

  binPath = with pkgs; lib.makeBinPath [ bash git nix ];

  wrap = program: ''
    chmod +x $out/bin/${program}
    wrapProgram $out/bin/${program} \
       --prefix PATH : "${binPath}" \
       --set DOTFILES_DIR ${dotfilesDir} \
       --set CACHE_HOST ${cacheHost} \
       --set CACHE_URL ${cacheUrl}
  '';

in stdenv.mkDerivation {
  name = "configHelper";

  src = ./.;

  buildInputs = with pkgs; [
    makeWrapper
  ];

  installPhase = ''
    mkdir -p $out/{bin,lib,share}
    cp -r $src/bin $out
    cp -r $src/lib $out
    cp -r $src/share $out
    ${wrap "config"}
    ${wrap "dump-network"}
    ${wrap "mkssh"}
  '';

  meta = with lib; {
    mainProgram = "config";
    description = "NixOS configuration manager";
    platforms = platforms.unix;
  };
}
