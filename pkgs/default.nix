{ lib, inputs, ... }:
self: super:

{
  orchis-kde = super.callPackage ./orchis-kde {};
  orca-slicer = super.callPackage ./orca-slicer { orca-slicer = super.orca-slicer; };
  ubports = super.callPackage ./ubports.nix {};
  photoloc = super.callPackage ./photoloc {};
  traderepublic-to-ghostfolio = super.callPackage ./traderepublic-to-ghostfolio {};
  vscode-update-helper = super.callPackage ./vscode-update-helper {};
  wa-restore-exif = super.callPackage ./wa-restore-exif {};
  somedl = super.callPackage ./somedl {};

  io-pdx-mesh = super.callPackage ./io-pdx-mesh {};
  blender-mcp = super.callPackage ./blender-mcp {};
  blender-pdx = self.callPackage ./blender-pdx {};

  codex-rotate = super.callPackage ./codex-rotate {};
}
