{ lib
, stdenvNoCC
, fetchurl
, unzip
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "io-pdx-mesh";
  version = "0.91";

  src = fetchurl {
    url = "https://github.com/ross-g/io_pdx_mesh/releases/download/${finalAttrs.version}/blender-io_pdx_mesh.zip";
    hash = "sha256-poPfCDGMtwABTH/po9FROeX7IxPH6YcVIEJj5Ikx98I=";
  };

  nativeBuildInputs = [ unzip ];

  sourceRoot = "io_pdx_mesh";

  # Blender 5 ships Python 3.13, which dropped the imp module.
  postPatch = ''
    sed -i 's/from imp import reload/from importlib import reload/' \
      __init__.py pdx_maya/maya_ui.py
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/extensions/user_default
    cp -r . $out/extensions/user_default/io_pdx_mesh
    runHook postInstall
  '';

  passthru.addonModule = "bl_ext.user_default.io_pdx_mesh";

  meta = {
    description = "Import and export Paradox Clausewitz .mesh and .anim files in Blender";
    homepage = "https://github.com/ross-g/io_pdx_mesh";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.all;
  };
})
