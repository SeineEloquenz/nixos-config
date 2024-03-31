{ config, ... }:
let
  conditionalGroups = if config.virtualisation.docker.enable then [ "docker" ] else [];
in
{
  isNormalUser = true;
  description = "Alexander Linder";
  extraGroups = [ "networkmanager" "wheel" ] ++ conditionalGroups;
  openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIItxbSCMoiWOx3nAVAj3Xsu1jiX6IRj4VCxWOxbbSeFH id_ed25519"
  ];
  icon = ./../files/avatar.jpg;
}
