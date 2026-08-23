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
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOmjCm8R6ih1kXzjUxiUFTwOeF4kkdcMWX24EO1fB7Sf connectbot"
    ];
    icon = ./../files/avatar.jpg;
  }

  (lib.mkIf config.virtualisation.docker.enable {
    extraGroups = [ "docker" ];
  })

  (lib.mkIf config.virtualisation.podman.enable {
    extraGroups = [ "podman" ];
  })

  (lib.mkIf config.services.printing.enable {
    extraGroups = [ "scanner" "lp" ];
  })

  {
    extraGroups = [ "adbusers" ];
  }
]
