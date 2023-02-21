{ config, pkgs, ... }:{
  home.packages = with pkgs; [
    abiword
    gnumeric
    pdfarranger
    xournalpp
  ];
}
