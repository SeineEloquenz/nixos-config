{ lib, ...}:

{
  deployment.keys.idrac-env = {
    name = "idrac.env";
    destDir = "/etc";
    keyCommand = lib.fleet.mkKey "idrac-env";
  };    

  virtualisation.oci-containers = {
    backend = "podman";
    containers.idrac = {
      image = "ghcr.io/seineeloquenz/docker-idrac-arm64:v0.4";
      ports = [
        "5800:5800" # Web
#        "5900:5900" # VNC
      ];
      environmentFiles = [
        "/etc/idrac.env"
      ];
    };
  };
}
