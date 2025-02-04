{ stdenv
, fetchFromGitHub
, pkgs
, ...}:

let
  script = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "trade-republic-to-ghostfolio";
    rev = "abf4dfb7442e206d2a3e4ef40d0549cad22ce3e9";
    hash = "sha256-kYCSJCjzHXW9PoT2MFl+6KOJvdWpNMbZ/R+zc2sRNZo=";
  } + "/script.py";
in

stdenv.mkDerivation rec {
  name = "traderepublic-to-ghostfolio";

  dontUnpack = true;

  propagatedBuildInputs = [
    (pkgs.python3.withPackages (ps: with ps; [ pandas ]))
  ];
  installPhase = "install -Dm755 ${script} $out/bin/${name}";
}
