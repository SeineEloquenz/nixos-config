{ pkgs, ... }:

{
  home.packages = [
    pkgs.codex
    pkgs.codex-rotate
    pkgs.tmux
  ];
}
