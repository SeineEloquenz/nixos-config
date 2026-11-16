{ lib, inputs, ... }:
self: super:

{
  gta-fix = super.callPackage ./gta-fix {};
  orca-slicer = super.callPackage ./orca-slicer { orca-slicer = super.orca-slicer; };
  ubports = super.callPackage ./ubports.nix {};
  photoloc = super.callPackage ./photoloc {};
  vscode-update-helper = super.callPackage ./vscode-update-helper {};
  wa-restore-exif = super.callPackage ./wa-restore-exif {};
  somedl = super.callPackage ./somedl {};
  terraform-provider-desec = super.callPackage ./terraform-provider-desec {};
  gtk-office-suite = super.callPackage ./gtk-office-suite {};
  fate-of-the-galaxy = super.callPackage ./fate-of-the-galaxy {};
}
