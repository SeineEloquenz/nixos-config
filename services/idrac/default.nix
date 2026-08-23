{ lib, ...}:

{
  sops.secrets.idrac-env = {
    sopsFile = lib.fleet.secretFile "idrac-env";
    format = "binary";
    path = "/etc/idrac.env";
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
