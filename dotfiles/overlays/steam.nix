final: prev: {
  steam = prev.steam.override ({ extraPkgs = pkgss: [], ... }: {
    extraPkgs = pkgss: (extraPkgs pkgss) ++ (with pkgss; [
      ncurses6
    ]);
  });
}
