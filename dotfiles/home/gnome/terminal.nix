{ ... }:
{
  programs.gnome-terminal.enable = true;
  programs.gnome-terminal.profile."b1dcc9dd-5262-4d8d-a863-c897e6d979b9" = {
    default = true;
    visibleName = "Default";
    audibleBell = false;
    backspaceBinding = "auto";
    deleteBinding = "auto";
  };

  dconf.settings = {
    "org/gnome/terminal/legacy" = {
      menu-accelerator-enabled = false;
      new-terminal-mode = "tab";
    };

    "org/gnome/terminal/legacy/keybindings" = {
      move-tab-left = "<Primary><Shift>Left";
      move-tab-right = "<Primary><Shift>Right";
      next-tab = "<Shift>Right";
      prev-tab = "<Shift>Left";
    };
  };
}
