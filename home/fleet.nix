{ pkgs, inputs, ... }:
{
  home.packages = [
    pkgs.colmena
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.infra
  ];
}
