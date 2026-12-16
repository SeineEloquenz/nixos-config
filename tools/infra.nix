{ pkgs }:

let
  tofu = pkgs.opentofu.withPlugins (p: [ p.bpg_proxmox pkgs.terraform-provider-desec ]);
in
pkgs.writeShellApplication {
  name = "infra";
  runtimeInputs = [ tofu pkgs.sops pkgs.git pkgs.openssh pkgs.jq pkgs.rbw ];
  excludeShellChecks = [ "SC2029" ];
  text = builtins.readFile ./infra.sh;
}
