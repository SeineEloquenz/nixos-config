{ pkgs, ... }:

{
  services.jellyfin = {
    enable = true;
    openFirewall = true;
  };

  environment.systemPackages = [ pkgs.mtv-dl ];
}
