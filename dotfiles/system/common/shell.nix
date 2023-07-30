{ pkgs, ... }:
{
  programs.fish = {
    enable = true;
  };

  # Crude fix until tide supports declarative configuration
  programs.fish.interactiveShellInit = ''
    set fish_greeting # Disable greeting
    bind \b 'backward-kill-word'
    bind \e\[3\;5~ 'kill-word'
  '';

  environment.shells = with pkgs; [ fish ];

  environment.systemPackages = with pkgs; [
    fishPlugins.tide
    fishPlugins.sponge
    fishPlugins.done
    fishPlugins.grc
    grc
  ];
}
