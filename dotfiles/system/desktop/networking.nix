{ config, pkgs, ... }:

{
  networking.networkmanager.enable = true;

  networking.usePredictableInterfaceNames = false;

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

  # Workaround https://github.com/NixOS/nixpkgs/issues/180175
  systemd.services.NetworkManager-wait-online = {
    serviceConfig = {
      ExecStart = [ "" "${pkgs.networkmanager}/bin/nm-online -q" ];
    };
  };
}
