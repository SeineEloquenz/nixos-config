{ config, pkgs, ... }:

{
  programs.adb.enable = true;
  users.users.alexa.extraGroups = [ "adbusers" ];
}
