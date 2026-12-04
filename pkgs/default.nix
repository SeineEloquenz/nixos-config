{ lib, inputs, ... }:
self: super:

{
  ghostfolio = self.callPackage ./ghostfolio { ghostfolio = super.ghostfolio; };
  gta-fix = self.callPackage ./gta-fix {};
  orca-slicer = self.callPackage ./orca-slicer { orca-slicer = super.orca-slicer; };
  ubports = self.callPackage ./ubports.nix {};
  photoloc = self.callPackage ./photoloc {};
  vscode-update-helper = self.callPackage ./vscode-update-helper {};
  wa-restore-exif = self.callPackage ./wa-restore-exif {};
  somedl = self.callPackage ./somedl {};
  terraform-provider-desec = self.callPackage ./terraform-provider-desec {};
  gtk-office-suite = self.callPackage ./gtk-office-suite {};
  fate-of-the-galaxy = self.callPackage ./fate-of-the-galaxy {};
  rpodder = self.callPackage ./rpodder {};
  victory = self.callPackage ./victory {};
}
