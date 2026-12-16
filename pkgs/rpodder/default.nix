{ lib
, stdenvNoCC
, rustPlatform
, fetchFromGitHub
, pkg-config
, aws-lc
, sqlite
, cacert
, bun
, nodejs
, writableTmpDirAsHomeHook
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "rpodder";
  version = "0-unstable-2026-12-16";

  src = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "rpodder";
    rev = "5c3c3bc5bc83586c234aac1465bfc8da11e09431";
    hash = "sha256-ElKdAYMnhnlO/7lD1xdlL4A1rOab5ovUEKDwydGixCc=";
  };

  cargoHash = "sha256-9TqHQSvQns8kN59pUGzVjEN0AplZ7zTb/sRtMFcce3g=";

  node_modules = stdenvNoCC.mkDerivation {
    pname = "${finalAttrs.pname}-node_modules";
    inherit (finalAttrs) version src;
    sourceRoot = "${finalAttrs.src.name}/web";

    nativeBuildInputs = [ bun writableTmpDirAsHomeHook ];

    dontConfigure = true;

    buildPhase = ''
      runHook preBuild
      bun install --cpu="*" --os="*" --frozen-lockfile --ignore-scripts --no-progress
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp -R node_modules $out
      runHook postInstall
    '';

    # Fixing up would make the fixed-output derivation reference store paths.
    dontFixup = true;

    outputHash = "sha256-G+d18Zz12NnZSkjk/NUcpdZZWIAHHxhifeKyxsiAqQA=";
    outputHashAlgo = "sha256";
    outputHashMode = "recursive";
  };

  web = stdenvNoCC.mkDerivation {
    pname = "${finalAttrs.pname}-web";
    inherit (finalAttrs) version src;
    sourceRoot = "${finalAttrs.src.name}/web";

    nativeBuildInputs = [ bun nodejs ];
    dontFixup = true;

    buildPhase = ''
      runHook preBuild
      cp -R ${finalAttrs.node_modules} node_modules
      chmod -R u+w node_modules
      patchShebangs node_modules
      bun run build
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp -R dist $out
      runHook postInstall
    '';
  };

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ aws-lc sqlite ];
  nativeCheckInputs = [ cacert ];

  cargoBuildFlags = [ "-p" "rpodder-server" ];
  cargoTestFlags = [ "-p" "rpodder-server" "-p" "rpodder-db" "-p" "rpodder-core" ];

  # rust-embed reads the web UI from web/dist at compile time.
  preBuild = ''
    cp -R ${finalAttrs.web} web/dist
  '';

  meta = {
    description = "gpodder.net compatible podcast sync server";
    homepage = "https://github.com/SeineEloquenz/rpodder";
    license = lib.licenses.agpl3Plus;
    mainProgram = "rpodder";
  };
})
