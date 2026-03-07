final: prev: {
  geary = final.callPackage "${
    prev.fetchFromGitHub {
      owner = "onny";
      repo = "nixpkgs";
      rev = "gearty-gtk4";
      sha256 = "sha256-iwyH6q633bqIX4CNYOfH/aroP21OiizVjVOXceGlRtg=";
    }
  }/pkgs/by-name/ge/geary/package.nix" { };
}
