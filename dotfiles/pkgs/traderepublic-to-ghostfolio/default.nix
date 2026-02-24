{ stdenv
, fetchFromGitHub
, pkgs
, ...}:

let
  script = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "trade-republic-to-ghostfolio";
    rev = "e0a78aa30d32c254f5f0aca52e8ada25829983b8";
    hash = "sha256-VeGJwInjwMsDeKQabzyeCs8HD+zRKsPVXk7gModFN8Y=";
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
