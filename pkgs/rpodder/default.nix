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
  version = "0-unstable-2026-11-23";

  src = fetchFromGitHub {
    owner = "SeineEloquenz";
    repo = "rpodder";
    rev = "401bae6c0029c0a5b04f1c089965965f911d78ac";
    hash = "sha256-N0uiFdW16CZW1TYzn+uJfnd40gaNiKDbL+AkgQQRCI4=";
  };

  cargoHash = "sha256-EZGEP0ZUJc3Z4mITGdzNH6Z8UhBeoe1Tvr7q2y3d2pg=";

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
