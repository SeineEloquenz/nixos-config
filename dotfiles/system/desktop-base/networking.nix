{ config, pkgs, ... }:{

  # Enable NetworkManager
  networking.networkmanager.enable = true;

  networking.usePredictableInterfaceNames = false;

  # Secrets
  networking.networkmanager.generic-networks = [
    "MondcarionGroup"
    "MondcarionMOBILE"
    "rednose"
    "Schwarzwaldklick"
    "Karl7"
    "KA-sWLAN"
    "KIT"
    "eduroam"
    "KIT-VPN"
    "Vodafone-4424"
    "Girls Gone Wireless"
  ];

  networking.networkmanager.specific-networks = [
    "MCG-VPN"
  ];
}
