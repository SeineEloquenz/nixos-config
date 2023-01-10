{ pkgs, stdenv, autoPatchelfHook, jdk, ... }:
stdenv.mkDerivation rec {
  pname = "azul-mission-control";
  version = "8.3.0.69";

  src = pkgs.fetchzip {
    url = "https://cdn.azul.com/zmc/bin/zmc${version}-ca-linux_x64.tar.gz";
    hash = "sha256-7fTTR6dWpjHcwVjramF0F+zSZ0qxgZOtuMugTqhBeyk=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  installPhase = ''
    mkdir -p $out/bin
    cp -r $src/Azul\ Mission\ Control/* $out
    chmod +x $out/zmc
    ln -s $out/zmc $out/bin/zmc
  '';  
}
