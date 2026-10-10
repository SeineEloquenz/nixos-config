{ config, pkgs, ... }:{
  services.printing.enable = true;
  services.printing.drivers = with pkgs; [
    gutenprint
    (hplipWithPlugin.override { withQt5 = false; })
    brlaser
    brgenml1lpr
    brgenml1cupswrapper
  ];
  hardware.sane.enable = true;
  hardware.sane.extraBackends = with pkgs; [
    sane-airscan
  ];
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    nssmdns6 = true;
  };
}
