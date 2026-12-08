{ lib, pkgs, ... }:
let
  cloud = "https://orca.eloque.nz";

  settings = builtins.toJSON {
    orca_api_url = cloud;
    orca_auth_url = cloud;
    orca_cloud_url = cloud;
    orca_pub_key = "local";
  };
in
{
  home.packages = [ pkgs.orca-slicer ];

  # OrcaSlicer rewrites its config on exit, so the keys are merged in rather than linked.
  home.activation.orcaSlicerCloud = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    conf="$HOME/.config/OrcaSlicer/OrcaSlicer.conf"
    run mkdir -p "$(dirname "$conf")"
    [ -s "$conf" ] || echo '{}' > "$conf"
    tmp="$(mktemp)"
    ${lib.getExe pkgs.jq} --argjson s '${settings}' '.app = ((.app // {}) + $s)' "$conf" > "$tmp"
    run mv "$tmp" "$conf"
  '';
}
