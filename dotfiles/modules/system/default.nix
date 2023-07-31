{ lib, ... }:{

  imports = [
    ./classes
    ./docker.nix
    ./gaming
    ./gnome
    ./graphics
    ./networks.nix
    ./theming.nix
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
