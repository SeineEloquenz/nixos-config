{ pkgs }:

pkgs.writeShellApplication {
  name = "wg-keys";
  runtimeInputs = [ pkgs.wireguard-tools pkgs.sops pkgs.jq pkgs.qrencode pkgs.git pkgs.gnused ];
  text = builtins.readFile ./wg-keys.sh;
}
