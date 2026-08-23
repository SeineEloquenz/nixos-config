{ pkgs, ... }:
{
  home.packages = with pkgs; [ colmena ];
}
