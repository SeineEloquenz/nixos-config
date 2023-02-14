{ config, pkgs, lib, ... }:

{

  environment.pathsToLink = [ "/share/zsh" ];  
  environment.systemPackages = [ pkgs.configurationhelper ];

}
