{ lib, inputs, ... }:
self: super:

let
  mkOrchis = variant: super.callPackage ./orchis-gtk {
    inherit variant;
    src = inputs.orchis-gtk;
    tweaks = [ "solid" "compact" "primary" "macos" "submenu" ];
  };
in
{
  abaddon-wrapped = super.callPackage ./abaddon-wrapped.nix {};
  orchis-gtk = lib.listToAttrs (map (variant: { name = variant; value = mkOrchis variant; }) [ "default" "purple" "pink" "red" "orange" "yellow" "green" "teal" "grey" ]); 
  orchis-kde = super.callPackage ./orchis-kde {};
  televido = super.callPackage ./televido.nix {};
  ubports = super.callPackage ./ubports.nix {};
  photoloc = super.callPackage ./photoloc {};
  vscode-update-helper = super.callPackage ./vscode-update-helper {};
  wa-restore-exif = super.callPackage ./wa-restore-exif {};
}
