{ config, pkgs, ... }:
{

  home.packages = [
    pkgs.git-crypt
  ];

  programs.git = {
    enable = true;
    lfs.enable = true;
    userName  = "Alexander Linder";
    userEmail = "seine@eloque.nz";
    delta.enable = true;
    extraConfig = {
      pull.rebase = true;
      init.defaultBranch = "main";
      core.autoclrf = "input";
    };
  };
}
