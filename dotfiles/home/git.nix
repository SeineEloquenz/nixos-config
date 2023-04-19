{ config, pkgs, ... }:
{
  programs.git = {
    enable = true;
    lfs.enable = true;
    userName  = "Alexander Linder";
    userEmail = "alexander.linder@mondcarion.group";
    delta.enable = true;
    extraConfig = {
      pull.rebase = true;
      url = {
        "git@git.scc.kit.edu:" = {
          insteadOf = "https://git.scc.kit.edu/";
        };
      };
    };
  };
}
