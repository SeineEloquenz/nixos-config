{ lib, ... }:{

  imports = [
    ./classes
    ./containers.nix
    ./cross-compile.nix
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
