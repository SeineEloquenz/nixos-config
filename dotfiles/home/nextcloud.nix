{ pkgs, ... }:

{
  services.nextcloud-client = {
    enable = true;
    startInBackground = true;
    homeSymlinks = [ "Documents" "Music" "Pictures" "Videos" ];
  };
}
