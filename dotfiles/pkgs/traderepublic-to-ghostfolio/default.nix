{ stdenv
, fetchFromGitHub
, pkgs
, ...}:

let
  script = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "trade-republic-to-ghostfolio";
    rev = "e5660f9ce9a070c456e7e8255de357657c5023a4";
    hash = "sha256-0dGHDt7WD45WYIwB9HNDaogsNEbUZRWgKOtOfwRgUDM=";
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
