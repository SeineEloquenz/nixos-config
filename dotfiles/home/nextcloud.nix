{ pkgs, ... }:

{
  services.nextcloud-client = {
    enable = true;
    homeSymlinks = [ "Documents" "Music" "Pictures" "Videos" ];
  };
}
