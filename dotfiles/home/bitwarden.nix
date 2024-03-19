{ pkgs, config, lib, ... }:{
  programs.rbw = {
    enable = true;
    settings = {
      base_url = "https://vault.eloque.nz";
      email = "alexander.linder@mondcarion.group";
      lock_timeout = 300;
      pinentry = pkgs.pinentry-curses;
    };
  };
}
