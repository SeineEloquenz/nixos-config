{ inputs, ... }:
self: super:

{
  orchis-gtk = super.callPackage ./orchis-gtk { src = inputs.orchis-gtk; tweaks = [ "solid" "compact" "primary" "macos" "submenu" ]; };
  orchis-kde = super.callPackage ./orchis-kde {};
  ubports = super.callPackage ./ubports.nix {};
}
