{ pkgs, lib, ... }:

{
  programs.fish.enable = true;
  xdg.hideDesktop = [ "fish" ];

  # greeting, keybindings, sponge, done and grc come from system/shared/shell.nix

  # nixpkgs fish plugins ship share/fish/vendor_*, which programs.fish.plugins
  # does not load, so tide has to come in through the profile
  home.packages = [ pkgs.fishPlugins.tide ];

  programs.fish.plugins = [
    {
      name = "tide-transient-prompt";
      src = pkgs.fetchFromGitHub {
        owner = "zzhaolei";
        repo = "transient.fish";
        rev = "a4a1998e26b78e109a49205b06fb1a67cc05c8be";
        hash = "sha256-xDBTOFr20wTqb4Y1nfRxOqSE/npQIrAVQGkh/nqeKQc=";
      };
    }
  ];

  home.activation = {
    configureTide = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      $DRY_RUN_CMD ${pkgs.fish}/bin/fish -c "tide configure --auto \
        --style=Classic \
        --prompt_colors='True color' \
        --classic_prompt_color=Dark \
        --show_time='24-hour format'\
        --classic_prompt_separators=Vertical \
        --powerline_prompt_heads=Sharp \
        --powerline_prompt_tails=Flat \
        --powerline_prompt_style='Two lines, frame' \
        --prompt_connection=Dotted \
        --powerline_right_prompt_frame=Yes \
        --prompt_connection_andor_frame_color=Darkest \
        --prompt_spacing=Sparse \
        --icons='Many icons' \
        --transient=Yes" &> /dev/null
    '';
  };
}
