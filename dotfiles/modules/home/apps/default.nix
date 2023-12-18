{ config, pkgs, lib, ...}:

{
  imports = [
    ./dev.nix
    ./office.nix
    ./texlive.nix
  ];

  options.profiles.apps = with lib; mkOption {
    type = with types; listOf (types.enum [ "dev" "office" "texlive" ]);
    default = [];
    description = "List of application profiles to install";
  };
}
