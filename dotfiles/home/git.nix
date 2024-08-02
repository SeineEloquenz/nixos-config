{ config, pkgs, ... }:
{

  home.packages = [
    pkgs.git-crypt
  ];

  home.file.".ssh/allowed_signers".text = ''
    * ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIItxbSCMoiWOx3nAVAj3Xsu1jiX6IRj4VCxWOxbbSeFH id_ed25519
  '';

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

      commit.gpgsign = true;
      gpg.format = "ssh";
      gpg.ssh.allowedSignersFile = "~/.ssh/allowed_signers";
      user.signingkey = "~/.ssh/id_ed25519.pub";
    };
  };
}
