{ stdenvNoCC
, fetchFromGitHub
, python3
}:

stdenvNoCC.mkDerivation {
  pname = "traderepublic-to-ghostfolio";
  version = "0-unstable-2026-05-18";

  src = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "trade-republic-to-ghostfolio";
    rev = "e5660f9ce9a070c456e7e8255de357657c5023a4";
    hash = "sha256-0dGHDt7WD45WYIwB9HNDaogsNEbUZRWgKOtOfwRgUDM=";
  };

  # patchShebangs points the script at this interpreter
  buildInputs = [ (python3.withPackages (ps: [ ps.pandas ])) ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 script.py $out/bin/traderepublic-to-ghostfolio
    substituteInPlace $out/bin/traderepublic-to-ghostfolio \
      --replace-fail ignored_symbols.json ${./ignored_symbols.json}
    runHook postInstall
  '';

  meta.mainProgram = "traderepublic-to-ghostfolio";
}
