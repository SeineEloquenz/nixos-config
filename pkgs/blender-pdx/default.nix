{ lib
, runCommandLocal
, makeWrapper
, blender
, io-pdx-mesh
, blender-mcp
}:

let
  addons = [ io-pdx-mesh.passthru.addonModule "blender_mcp" ];
in
runCommandLocal "blender-pdx-${blender.version}" {
  nativeBuildInputs = [ makeWrapper ];

  meta = blender.meta // {
    description = "Blender with the Paradox mesh exporter and MCP addon enabled";
    mainProgram = "blender-pdx";
  };
} ''
  mkdir -p $out/scripts/addons
  cp ${blender-mcp}/share/blender/addons/blender_mcp.py $out/scripts/addons/

  makeWrapper ${lib.getExe blender} $out/bin/blender-pdx \
    --set BLENDER_USER_EXTENSIONS ${io-pdx-mesh}/extensions \
    --set BLENDER_USER_SCRIPTS $out/scripts \
    --add-flags "--addons ${lib.concatStringsSep "," addons}"
''
