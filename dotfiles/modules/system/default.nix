{ lib, ... }:{

  imports = [
    ./classes
    ./cross-compile.nix
    ./docker.nix
    ./gaming
    ./gnome
    ./graphics
    ./networks.nix
    ./user-icons.nix
  ];

  options = {
    desktop = lib.mkOption {
      type = with lib.types; enum [ "gnome" ];
      default = "gnome";
      description = "Which desktop to use";
    };
  };

}
