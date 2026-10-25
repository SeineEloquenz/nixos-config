{ ... }:

{
  services.nc-sync = {
    enable = true;
    server = "https://cloud.eloque.nz";
    homeSymlinks = [ "Documents" "Music" "Pictures" "Videos" ];
    # phone uploads stay on the server, as with the old client's selective sync
    exclude = [ "/Photos/**" ];
  };
}
