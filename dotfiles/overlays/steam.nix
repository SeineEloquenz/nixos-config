final: prev: {
  steam = prev.steam.override {
    extraPkgs = pkgs: with pkgs; [
      ncurses6
      nspr
      nss
    ];
  };
}
