{ pkgs, ... }:
{
  hardware.openrazer.enable = true;
  hardware.openrazer.users = [ "alexa" ];
}
