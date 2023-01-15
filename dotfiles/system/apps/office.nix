{ config, pkgs, ... }:{
  environment.systemPackages = with pkgs; [
    libreoffice
    pdfarranger
    xournalpp
  ];
}
