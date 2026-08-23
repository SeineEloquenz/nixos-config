{ lib, inputs, ... }:
self: super:

let
  mkOrchis = variant: super.callPackage ./orchis-gtk {
    inherit variant;
    src = inputs.orchis-gtk;
    tweaks = [ "solid" "compact" "primary" "macos" "submenu" ];
    icon = "nixos";
  };
in
{
  orchis-gtk = lib.listToAttrs (map (variant: { name = variant; value = mkOrchis variant; }) [ "default" "purple" "pink" "red" "orange" "yellow" "green" "teal" "grey" ]); 
  orchis-kde = super.callPackage ./orchis-kde {};
  orca-slicer = super.callPackage ./orca-slicer { orca-slicer = super.orca-slicer; };
  ubports = super.callPackage ./ubports.nix {};
  photoloc = super.callPackage ./photoloc {};
  traderepublic-to-ghostfolio = super.callPackage ./traderepublic-to-ghostfolio {};
  vscode-update-helper = super.callPackage ./vscode-update-helper {};
  wa-restore-exif = super.callPackage ./wa-restore-exif {};
  somedl = super.callPackage ./somedl {};
}
