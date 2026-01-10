{ stdenv
, fetchFromGitHub
, pkgs
, ...}:

let
  script = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "trade-republic-to-ghostfolio";
    rev = "4361d933cade8887914ef212eb9a61b76d3c717c";
    hash = "sha256-KGcyzwGBZJoUjhvevtw1FoJWs8Le2XzYeTvn1q+zYOM=";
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
