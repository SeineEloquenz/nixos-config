{ stdenv
, fetchFromGitHub
, pkgs
, ...}:

let
  script = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "trade-republic-to-ghostfolio";
    rev = "ea00cd104fcc87072a63f45907622ec0de3fe63a";
    hash = "sha256-dlJShwRZ/PhleRGbac+0/9yaVDJAHofjclJzg6fsqKw=";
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
