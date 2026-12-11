{ lib
, rustPlatform
, fetchFromGitHub
, pkg-config
, sqlite
, cacert
}:

rustPlatform.buildRustPackage {
  pname = "localorcacloud";
  version = "0.2.1-unstable-2026-12-11";

  src = fetchFromGitHub {
    owner = "Menisk7";
    repo = "LocalOrcaCloud";
    rev = "ea88976d4364cd7e5f188604a665fc8fbc98e410";
    hash = "sha256-OxcnEBYBCw7zAXJoR4Amq/YKfv5d+z+iz1h3WvwcTYI=";
  };

  cargoHash = "sha256-FqIUXbp5s0mxC1qEBxuUvHLHebqIADiGOpW1HY2yWqo=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ sqlite ];
  nativeCheckInputs = [ cacert ];

  meta = {
    description = "Self-hosted OrcaSlicer cloud sync";
    homepage = "https://github.com/Menisk7/LocalOrcaCloud";
    license = lib.licenses.asl20;
    mainProgram = "localorcacloud";
  };
}
