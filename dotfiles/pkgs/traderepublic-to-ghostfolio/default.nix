{ stdenv
, fetchFromGitHub
, pkgs
, ...}:

let
  script = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "trade-republic-to-ghostfolio";
    rev = "0c7d2fc04d9772e6ec6a8bba6da4b6c92f8de6d3";
    hash = "sha256-PEgaYxAYc55sONFWY7OebDfXUqfYSU8iqj7hiyMHrrY=";
  } + "/script.py";
in

stdenv.mkDerivation rec {
  name = "traderepublic-to-ghostfolio";

  dontUnpack = true;

  propagatedBuildInputs = [
    (pkgs.python3.withPackages (ps: with ps; [ pandas ]))
  ];
  installPhase = ''
    install -Dm755 ${script} $out/bin/${name}
    sed -i "s|ignored_symbols.json|${./ignored_symbols.json}|g" $out/bin/traderepublic-to-ghostfolio
  '';
}
