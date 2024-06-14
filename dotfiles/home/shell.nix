{ pkgs, lib, ... }:

{
  programs.fish.enable = true;
  xdg.hideDesktop = [ "fish" ];

  # Crude fix until tide supports declarative configuration
  programs.fish.interactiveShellInit = ''
    set fish_greeting # Disable greeting
    bind \b 'backward-kill-word'
    bind \e\[3\;5~ 'kill-word'
  '';

  programs.fish.plugins = with pkgs.fishPlugins; [
    { name = "tide"; src = tide; }
    { name = "sponge"; src = sponge; }
    { name = "done"; src = done; }
    { name = "grc"; src = grc; }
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

  programs.tmux = {
    enable = true;
    historyLimit = 10000;
    clock24 = true;
    terminal = "tmux-256color";
    plugins = [ pkgs.tmuxPlugins.resurrect ];
  };

  home.packages = [
    pkgs.fishPlugins.tide
    pkgs.grc
  ];
}
