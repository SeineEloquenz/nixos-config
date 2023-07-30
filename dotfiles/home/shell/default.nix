{ pkgs, ... }:

{
  programs.gnome-terminal.profile."b1dcc9dd-5262-4d8d-a863-c897e6d979b9".customCommand = "fish";

  programs.fish.enable = true;

  # Crude fix until tide supports declarative configuration
  programs.fish.interactiveShellInit = ''
    echo 2 1 3 2 2 2 1 2 2 4 3 2 2 y | tide configure &> /dev/null

    set fish_greeting # Disable greeting
    bind \b 'backward-kill-word'
    bind \e\[3\;5~ 'kill-word'
  '';

  programs.fish.plugins = with pkgs.fishPlugins; [
    { name = "tide"; src = tide; }
    { name = "sponge"; src = sponge; }
    { name = "done"; src = done; }
    { name = "grc"; src = grc; }
  ];

  home.packages = [ pkgs.grc ];
}
