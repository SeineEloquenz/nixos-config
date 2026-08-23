{ config, pkgs, ... }:
{

  home.file.".ssh/allowed_signers".text = ''
    * ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIItxbSCMoiWOx3nAVAj3Xsu1jiX6IRj4VCxWOxbbSeFH id_ed25519
  '';

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
  };

  programs.git = {
    enable = true;

    signing = {
      format = "ssh";
      key = "~/.ssh/id_ed25519.pub";
      signByDefault = true;
    };

    lfs.enable = true;
    settings = {
      pull.rebase = true;
      push.autoSetupRemote = true;

      init.defaultBranch = "main";
      core.autocrlf = "input";

      gpg.ssh.allowedSignersFile = "~/.ssh/allowed_signers";

      user.name = "Alexander Linder";
      user.email = "seine@eloque.nz";
    };
  };
}
