{ lib
, pkgs
, stdenv
, dotfilesDir
, cacheHost
, cacheUrl
}:

let

  binPath = with pkgs; lib.makeBinPath [ bash git nix ];

in stdenv.mkDerivation {
  name = "configHelper";

  src = ./.;

  buildInputs = with pkgs; [
    makeWrapper
  ];

  installPhase = ''
    mkdir -p $out/{bin,share}
    cp -r $src/bin $out
    cp -r $src/share $out
    chmod +x $out/bin/config
    wrapProgram $out/bin/config \
       --prefix PATH : "${binPath}" \
       --set DOTFILES_DIR ${dotfilesDir} \
       --set CACHE_HOST ${cacheHost} \
       --set CACHE_URL ${cacheUrl}
  '';

  meta = with lib; {
    mainProgram = "config";
    description = "NixOS configuration manager";
    platforms = platforms.unix;
  };
}
