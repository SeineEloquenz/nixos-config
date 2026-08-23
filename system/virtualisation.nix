{ pkgs, ... }:

{
  virtualisation.libvirtd.enable = true;
  environment.systemPackages = [ pkgs.gnome-boxes ];
}
