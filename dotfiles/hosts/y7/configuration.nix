{ config, pkgs, ... }:

{
  imports = [
    ./../../conditionals/gaming
  ];

  system.graphics.vendor = "amd";
}
