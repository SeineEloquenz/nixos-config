{ pkgs, ... }:

{
  virtualisation.libvirtd = {
    enable = true;
    # x86_64 guests only; the full qemu adds emulators for every architecture (~650 MB)
    qemu.package = pkgs.qemu_kvm;
  };
  environment.systemPackages = [ pkgs.gnome-boxes ];
}
