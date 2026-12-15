{ pkgs }:

pkgs.writeShellApplication {
  name = "sops-keys";
  runtimeInputs = [ pkgs.sops pkgs.git pkgs.gnused pkgs.gnugrep pkgs.findutils pkgs.openssh ];
  text = builtins.readFile ./sops-keys.sh;
}
