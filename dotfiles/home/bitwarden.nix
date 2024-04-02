{ pkgs, config, lib, ... }:{
  programs.rbw = {
    enable = true;
    settings = {
      base_url = "https://vault.eloque.nz";
      email = "seine@eloque.nz";
      lock_timeout = 300;
      pinentry = pkgs.pinentry-curses;
    };
  };
}
