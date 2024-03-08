{ config, pkgs, ... }:
{

  home.packages = [
    pkgs.git-crypt
  ];

  programs.git = {
    enable = true;
    lfs.enable = true;
    userName  = "Alexander Linder";
    userEmail = "alexander.linder@mondcarion.group";
    delta.enable = true;
    extraConfig = {
      pull.rebase = true;
      init.defaultBranch = "main";
    };
  };
}
