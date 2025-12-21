{ config
, lib
, ... }:

lib.mkMerge [
  {
    isNormalUser = true;
    description = "Alexander Linder";
    extraGroups = [ "networkmanager" "wheel" "kvm" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIItxbSCMoiWOx3nAVAj3Xsu1jiX6IRj4VCxWOxbbSeFH id_ed25519"
    ];
    icon = ./../files/avatar.jpg;
  }

  (lib.mkIf config.virtualisation.docker.enable {
    extraGroups = [ "docker" ];
  })

  (lib.mkIf config.services.printing.enable {
    extraGroups = [ "scanner" "lp" ];
  })

  (lib.mkIf config.programs.adb.enable {
    extraGroups = [ "adbusers" ];
  })
]
