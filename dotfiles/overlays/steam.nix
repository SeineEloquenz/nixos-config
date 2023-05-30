final: prev: {
  steam = prev.steam.override {
    extraPkgs = pkgs: [ pkgs.ncurses6 ];
  };
}
