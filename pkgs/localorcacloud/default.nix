{ lib
, rustPlatform
, fetchFromGitHub
, pkg-config
, sqlite
, cacert
}:

rustPlatform.buildRustPackage {
  pname = "localorcacloud";
  version = "0.1.0-unstable-2026-12-07";

  src = fetchFromGitHub {
    owner = "Menisk7";
    repo = "LocalOrcaCloud";
    rev = "2a852f836d34ad9848ee3cefa68eb6adc317a52a";
    hash = "sha256-FCKFbIAeQ+1+bCrvZh/7eBx9h1I1DbVKNn+r8wjm4/g=";
  };

  # The patches touch Cargo.lock, so they have to reach the vendored dependencies too.
  cargoPatches = [
    ./trust-proxy.patch
    ./oidc.patch
  ];

  cargoHash = "sha256-Ef8U/5zdtHNUy7JMMLeWz1fefqlE7Pmih/CLJPZsRxo=";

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
